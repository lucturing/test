module BatchTrackers
  module Processors
    # Limited transfers are transfers that need velocity controls run in aggregate
    # across the account to ensure its within limits
    class LimitedTransfers
      attr_reader :batch, :limit_type

      delegate :account, to: :batch

      def initialize(batch:, limit_type:)
        @batch = batch
        @limit_type = limit_type
      end

      def to_process
        @to_process ||=
          Transfer.unprocessed.not_canceled.not_errored.where(
            account: account,
            batch_tracker: batch,
            limit_type: limit_type
          )
      end

      def process
        limit_violations.present? ? handle_limit_violation : send_batch
      end

      def send_batch
        to_process
          .pluck(:id)
          .each_with_index do |xfer_id, idx|
            # need to introduce a little space b/c TP has load issues
            Transfers::SubmittalJob
              .set(wait_until: (idx + 1).seconds.from_now)
              .perform_later(transfer_id: xfer_id)
          end
        SystemLog.create(
          context: 'info',
          event: "#{batch.batch_type}_#{limit_type}_processed",
          message: 'Batch successfully processed',
          data: {
            date: Date.current,
            batch_id: batch.id
          },
          object: account
        )
      end

      def handle_limit_violation
        # @todo - for now, we're gonna check the periods for the limit type
        # and if ANY fail, we cancel the whole batch. This is going to move to a
        # selective qualifier for which should run and which to cancel later.
        batch.update(
          notes:
            "Account exceeds #{limit_violations.join(', ')} limit(s) - canceling batch transfers"
        )

        to_process.map do |xfer|
          xfer.cancel!(by_user: false)
          xfer.update(
            error_message:
              'The account for this transfer has exceeded your transfer limit. Please reschedule this transfer for another day or reach out to your Concierge for assistance.'
          )
        end
      end

      def limit_violations
        return @limit_violations if @limit_violations
        @limit_violations = []

        LimitRestriction::VALID_PERIODS.map do |period|
          limit = limit_for(period)
          velocity = velocity_for(period)

          if limit.amount_in_cents < velocity
            SystemLog.create(
              context: 'error',
              event: "#{limit_type}_transfer_limit_exceeded",
              message:
                "Account exceeds #{limit_type} limit - transfers for #{Date.current} canceled",
              data: {
                limit_type: limit_type,
                batch_id: batch.id
              },
              object: account
            )
            @limit_violations << period
          end
        end
        @limit_violations
      end

      def velocity_for(period)
        historical =
          Transfer.not_canceled.not_errored.where(
            account: account,
            processed_at: LimitRestriction.range_for(period),
            limit_type: limit_type,
            bypass_ach_limit: false
          )

        Transfer
          .where(
            id:
              (
                historical.pluck(:id) +
                  to_process.where(bypass_ach_limit: false).pluck(:id)
              ).uniq
          )
          .sum(:amount_in_cents)
      end

      def limit_for(period)
        lre =
          account.limit_restriction_for(period: period, limit_type: limit_type)

        unless lre
          msg =
            "Account has no limit restriction for #{period}. Please action now"
          batch.update(notes: msg)
          Canary::Escalations::Sre.notify(
            msg,
            {
              account_id: account.id,
              limit_type: limit_type,
              period: period,
              batch_id: batch.id
            }
          )
          return nil
        end
        lre
      end
    end
  end
end
