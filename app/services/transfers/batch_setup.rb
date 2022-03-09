module Transfers
  class BatchSetup
    include ApplicationHelper
    SENT_STATUS_CHECK_DAYS_AGO = 14
    SENT_CHECK_STATUS_CHECK_DAYS_AGO = 95

    def enqueue_sameday_batch
      run_xfer_batch(service: Transfer::SAMEDAY_SERVICE)
    end

    def enqueue_standard_batch
      run_xfer_batch(service: Transfer::DEFAULT_SERVICE)
    end

    def enqueue_status_checks
      base =
        Transfer
          .where.not(processed_at: nil)
          .where.not(tp_id: nil)
          .where.not(provider: 'check_issue')
      base
        .where.not(status: Transfer::COMPLETED_STATUSES)
        .or(
          base.where(
            status: 'sent',
            processed_at:
              SENT_STATUS_CHECK_DAYS_AGO.days.ago.beginning_of_day..Time.current
                .utc
          )
        )
        .find_each do |xfer|
          Transfers::UpdaterJob.perform_later(transfer_id: xfer.id)
        end

      check_base =
        Transfer
          .where.not(processed_at: nil)
          .where.not(tp_id: nil)
          .where.not(provider: 'check_issue')
      check_base
        .where(provider: 'check_issue')
        .or(
          check_base.where(
            status: 'sent',
            provider: 'check_issue',
            processed_at:
              SENT_CHECK_STATUS_CHECK_DAYS_AGO.days.ago.beginning_of_day..Time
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

    def record_batch_running(batch_type)
      BatchTracker.create(
        batch_type: batch_type,
        scope: BatchTracker::GLOBAL_BATCH_KEY,
        schedule_date: Date.current,
        started_at: Time.current,
        notes: 'Process has run today'
      )
    end

    def run_xfer_batch(service:)
      batch_type = BatchTracker.xfer_batch_type_for(service)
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
          channel: :eng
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
              scope: Account.name,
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
