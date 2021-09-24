module Transfers
  class BatchProcessor
    SENT_STATUS_CHECK_DAYS_AGO = 14

    class << self
      def enqueue_sameday_batch
        base =
          Transfer.unprocessed.not_canceled.sameday.where(
            'process_on <= ?',
            Date.current
          )

        # For each account to get processed in this run through
        base
          .distinct(:account_id)
          .pluck(:account_id)
          .map do |account_id|
            # Create a batch for the account for this batch type
            batch =
              BatchTracker.create(
                batch_type: 'sameday_transfers',
                schedule_date: Date.current,
                started_at: Time.current,
                account_id: account_id
              )
            base.where(account_id: account_id).update_all(batch_tracker: batch)
            BatchTrackers::ProcessorJob.perform_later(id: batch.id)
          end
      end

      def enqueue_standard_batch
        base =
          Transfer.unprocessed.not_canceled.standard.where(
            'process_on <= ?',
            Date.current
          )

        # For each account to get processed in this run through
        base
          .distinct(:account_id)
          .pluck(:account_id)
          .map do |account_id|
            # Create a batch for the account for this batch type
            batch =
              BatchTracker.create(
                batch_type: 'standard_transfers',
                schedule_date: Date.current,
                started_at: Time.current,
                account_id: account_id
              )
            base.where(account_id: account_id).update_all(batch_tracker: batch)
            BatchTrackers::ProcessorJob.perform_later(id: batch.id)
          end
        enqueue_canceled_recurring_checks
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
    end
  end
end
