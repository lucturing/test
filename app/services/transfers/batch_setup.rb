module Transfers
  class BatchSetup
    SENT_STATUS_CHECK_DAYS_AGO = 14

    class << self
      def cents_to_dollars(amt)
        ('%.2f' % (amt.to_i.to_f / 100))
          .reverse
          .gsub(/(\d{3})(?=\d)/, '\\1,')
          .reverse
      end

      def cents_to_dollars_string(amt)
        amount = cents_to_dollars(amt)
        amt.to_i < 0 ? "- $#{amount.gsub('-', '')}" : "$#{amount}"
      end

      def record_batch_running(batch_type)
        BatchTracker.create(
          batch_type: BatchTracker::SAMEDAY_TRANSFER_KEY,
          schedule_date: Date.current,
          started_at: Time.current,
          notes: 'Process has run today'
        )
      end

      def enqueue_sameday_batch
        run_xfer_batch(service: Transfer::SAMEDAY_SERVICE)
      end

      def enqueue_standard_batch
        run_xfer_batch(service: Transfer::DEFAULT_SERVICE)
      end

      def enqueue_status_checks
        base = Transfer.where.not(processed_at: nil).where.not(tp_id: nil)
        base
          .where.not(status: Transfer::COMPLETED_STATUSES)
          .or(
            base.where(
              status: 'sent',
              processed_at:
                SENT_STATUS_CHECK_DAYS_AGO.days.ago.beginning_of_day..Time
                  .current.utc
            )
          )
          .find_each do |xfer|
            Transfers::UpdaterJob.perform_later(transfer_id: xfer.id)
          end
      end

      def enqueue_canceled_recurring_checks
        Canary::Feeder.trigger(
          'transfers.standard_batch_canceled_check',
          {
            ids:
              Transfer
                .canceled
                .from_recurring
                .where(process_on: 1.day.ago.to_date..Date.current)
                .pluck(:id),
            async: true
          }
        )
      end

      private

      def run_xfer_batch(service:)
        batch_type =
          if service == Transfer::SAMEDAY_SERVICE
            BatchTracker::SAMEDAY_TRANSFER_KEY
          else
            BatchTracker::STANDARD_TRANSFER_KEY
          end
        record_batch_running(batch_type)

        base =
          Transfer
            .unprocessed
            .not_canceled
            .send(service.to_sym)
            .where('process_on <= ?', Date.current)
            .where(batch_tracker_id: nil)

        LimitRestriction::ALL_LIMIT_TYPES.map do |limit_type|
          sum = base.where(limit_type: limit_type).sum(:amount_in_cents)
          Canary::Escalations::Slack.notify(
            "#{batch_type.split('_').map(&:capitalize).join(' ')} - #{limit_type} - Sum to process: #{cents_to_dollars_string(sum)}",
            channel: :cx
          )
        end

        base
          .distinct(:account_id)
          .pluck(:account_id)
          .map do |account_id|
            # Create a batch for the account for this batch type
            batch =
              BatchTracker.create(
                batch_type: batch_type,
                schedule_date: Date.current,
                started_at: Time.current,
                account_id: account_id
              )
            base
              .where(account_id: account_id)
              .update_all(batch_tracker_id: batch.id)
            BatchTrackers::ProcessorJob.perform_later(id: batch.id)
          end

        enqueue_canceled_recurring_checks
      end
    end
  end
end
