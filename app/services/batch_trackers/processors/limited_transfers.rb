module BatchTrackers
  module Processors
    module LimitedTransfers
      attr_reader :batch, :limit_type

      def initialize(batch:, limit_type:)
        @batch = batch
        @limit_type = limit_type
      end

      def process
        limit_violations.present? ? handle_limit_violation : run_it
      end

      def to_process
        @to_process ||=
          Transfer.unprocessed.not_canceled.not_errored.where(
            account: account,
            batch: batch,
            limit_type: limit_type
          )
      end

      def velocity_for(period)
        previously_processed =
          Transfer.not_canceled.not_errored.where(
            account: account,
            processed_on: LimitRestriction.range_for(period)
          )

        Transfer
          .where(
            id: (previously_processed.pluck(:id) + to_process.pluck(:id)).uniq
          )
          .sum(:amount_in_cents)
      end

      def limit_for(period)
        lre =
          account.limit_restrictions.active.find_by(
            period: period,
            limit_type: lt
          )

        unless lre
          ErrorLog.create(
            location: "#{self.class}#validate_amount",
            message:
              "Account has no limit restriction for #{period}. Please action now",
            data: {
              account_id: account.id,
              limit_type: limit_type,
              period: period,
              batch_id: batch.id
            },
            source: account
          )
          return nil
        end
        lre
      end

      def limit_violations
        return @limit_violations if @limit_violations
        @limit_violations = []

        LimitRestriction::VALID_PERIODS.map do |period|
          limit = limit_for(period)
          velocity = velocity_for(period)

          @limit_violations << period if limit_for.amount_in_cents < velocity
        end
        @limit_violations
      end

      def run_it
        to_process
          .pluck(:id)
          .map do |xfer_id|
            Transfers::SubmittalJob.perform_later(transfer_id: xfer_id)
          end
      end

      # @todo - for now, we're gonna check the periods for the limit type
      # and if ANY fail, we cancel the whole batch. This is going to move to a
      # selective qualifier for which should run and which to cancel later.
      def handle_limit_violation
        ErrorLog.create(
          location: "#{self.class}#process",
          message: "Account exceeds #{lt} limit - canceling batch transfers",
          data: {
            account_id: account.id,
            limit_type: lt,
            period: period,
            batch_id: batch.id
          },
          source: account
        )
        to_process.map do |xfer|
          xfer.cancel!(by_user: false)
          xfer.update(
            error_message:
              'The account for this transfer has exceeded its transfer limit. Please reschedule this transfer for another day or reach out to your Concierge for assistance.'
          )
        end
      end
    end
  end
end
