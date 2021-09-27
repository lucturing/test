module Transfers
  class BatchProcessor
    SENT_STATUS_CHECK_DAYS_AGO = 14

    class << self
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

      def enqueue_standard_batch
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

      def enqueue_sameday_batch
        base =
          Transfer.unprocessed.not_canceled.where(
            'process_on <= ?',
            Date.current
          )
        sameday = base.sameday
        wire =
          base.where(
            to_type: 'Counterparty',
            to_id: Counterparty.wire.pluck(:id)
          )
        sameday_or_wires = sameday.or(wire)

        Transfer::PROVIDERS.map do |provider|
          ready_ids = sameday_or_wires.send(provider.to_sym).pluck(:id)
          ready_ids.map do |xfer_id|
            Transfers::SubmittalJob.perform_later(transfer_id: xfer_id)
          end
          Canary::Feeder.trigger(
            'transfers.send_batch_notification',
            { count: ready_ids.count, provider: provider, service: 'sameday' }
          )
        end
      end

      def enqueue_status_checks
        base = Transfer.where.not(processed_at: nil).where.not(tp_id: nil)
        base
          .where.not(status: Transfer::COMPLETED_STATUSES)
          .or(base.where(status: 'sent', processed_at: status_check_range))
          .find_each do |xfer|
            Transfers::UpdaterJob.perform_later(transfer_id: xfer.id)
          end
      end

      def status_check_range
        SENT_STATUS_CHECK_DAYS_AGO.days.ago.beginning_of_day..Time.current.utc
      end
    end
  end
end
