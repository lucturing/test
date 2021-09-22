module Transfers
  class BatchProcessor
    SENT_STATUS_CHECK_DAYS_AGO = 14

    class << self
      def enqueue_sameday_batch
        batch =
          BatchTracker.create(
            batch: 'sameday_transfer',
            schedule_date: Date.current,
            started_at: Time.current
          )
        base =
          Transfer.unprocessed.not_canceled.sameday.where(
            'process_on <= ?',
            Date.current
          )
        base.update_all(batch_tracker: batch)

        Transfer::PROVIDERS.map do |provider|
          ready_ids = base.send(provider.to_sym).pluck(:id)
          ready_ids.map do |xfer_id|
            Transfers::SubmittalJob.perform_later(transfer_id: xfer_id)
          end
          Canary::Feeder.trigger(
            'transfers.send_batch_notification',
            { count: ready_ids.count, provider: provider, service: 'sameday' }
          )
        end
      end

      def enqueue_standard_batch
        batch =
          BatchTracker.create(
            batch: 'standard_transfer',
            schedule_date: Date.current,
            started_at: Time.current
          )
        base =
          Transfer.unprocessed.not_canceled.standard.where(
            'process_on <= ?',
            Date.current
          )
        Transfer::PROVIDERS.map do |provider|
          ready_ids = base.send(provider.to_sym).pluck(:id)
          ready_ids.map do |xfer_id|
            Transfers::SubmittalJob.perform_later(transfer_id: xfer_id)
          end
          Canary::Feeder.trigger(
            'transfers.send_batch_notification',
            { count: ready_ids.count, provider: provider, service: 'standard' }
          )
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
