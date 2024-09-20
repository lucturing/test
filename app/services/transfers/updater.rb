module Transfers
  class Updater
    include Astra::Authorizable
    attr_reader :transfer, :previous_status

    def initialize(transfer:)
      @transfer = transfer
      @previous_status = transfer.status
    end

    def process
      return false unless transfer_data_queryable?

      ensure_authorization if transfer.astra_deposit?
      return unless upstream_data && upstream_data.status

      transfer.update(
        effective_date:,
        status:,
        check_number: upstream_data.check_number,
        tp_error: upstream_data.error,
        cleared_at:,
        scheduled_settlement:
      )
      after_processing

      transfer
    end

    def transfer_data_queryable?
      transfer.tp_id.present? ||
        (transfer.astra_deposit? && transfer.astra_routine.present?)
    end

    def cleared_at
      return transfer.cleared_at if transfer.cleared_at?

      if transfer.astra_deposit?
        transfer.trans.minimum(:clearance_processed_at)
      elsif upstream_data.status == 'cleared' && previous_status != 'cleared'
        Time.current
      end
    end

    def effective_date
      if transfer.astra_deposit?
        Date.parse(upstream_data.updated)
      elsif transfer.ach? || transfer.zeta_ach?
        upstream_data.effective_date
      elsif transfer.external_book? || transfer.wire?
        transfer.created_at.to_date
      end
    end

    def status
      if transfer.astra_deposit? && upstream_data.status == 'processed'
        Transfer::SENT_STATUS
      else
        upstream_data.status
      end
    end

    def scheduled_settlement
      return transfer.scheduled_settlement if transfer.scheduled_settlement?

      upstream_data.scheduled_settlement ||
        upstream_data.estimated_clearing_date
    end

    def upstream_data
      unless HiddenTemple::Client.online? && transfer.tp_id
        return transfer.upstream_data
      end

      @upstream_data ||=
        if transfer.ach? || transfer.internal_ach? || transfer.astra?
          OpenStruct.new(HiddenTemple::Ach.new(transfer:).retrieve)
        elsif transfer.external_book?
          OpenStruct.new(HiddenTemple::Book.new(transfer:).retrieve)
        elsif transfer.wire?
          OpenStruct.new(HiddenTemple::Wire.new(transfer:).retrieve)
        elsif transfer.check?
          OpenStruct.new(HiddenTemple::Check.new(transfer:).retrieve)
        end
    end

    private

    def after_processing
      unless transfer.status.in?(Transfer::COMPLETED_STATUSES)
        update_at =
          if transfer.external_book? || transfer.wire?
            30.seconds.from_now
          else
            1.hour.from_now
          end
        UpdaterJob
          .set(wait_until: update_at)
          .perform_later(transfer_id: transfer.id)
        return
      end

      if transfer.status == 'sent'
        handle_sent
      elsif transfer.status.in?(%w[error returned])
        alert_fraud_integration
        respond_to_bad_statuses
        handle_linked_automation_instances
      elsif transfer.status.in?(%w[cleared])
        handle_check_clearance
      elsif transfer.status.in?(%w[expired stop_payment dishonored])
        handle_check_refund
      end
      if transfer.from_bill_payment?
        transfer.bill_payment.bill&.create_upcoming_payments
      end
      transfer.account.update_trust_level
    end

    def handle_sent
      transfer.fee_adjustments.processable.map(&:process)
    end

    def alert_fraud_integration
      # Fraud::SubmitTransferJob.perform_later(
      #   transfer_id: transfer.id,
      #   chargeback: true
      # )
    end

    def handle_linked_automation_instances
      return if transfer.recurring_transfer.blank?

      # If we've already marked the nearest automation instance
      # as errored, don't do anything.
      return if transfer.spawned_automation_instances.first&.errored?

      # Find the nearest automation instance for this transfer's recurring
      # transfer that has not been processed and mark it as errored.
      transfer
        .spawned_automation_instances
        .pending
        .unprocessed
        .first
        &.mark_errored(
          error_message:
            (
              transfer.returned_error_object&.message ||
                Transfers::TransfersErrors::CANCELED_MESSAGE
            ).sub('transfer', 'automation')
        )
    end

    def respond_to_bad_statuses
      if transfer.status == 'error' && previous_status != 'error'
        Responders::Errored.new(xfer: transfer).process
      elsif transfer.status == 'returned' && previous_status != 'returned'
        Responders::Returned.new(xfer: transfer).process
      end
    end

    def handle_check_clearance
      return unless transfer.status == 'cleared' && previous_status != 'cleared'

      Responders::Cleared.new(xfer: transfer).process
    end

    def handle_check_refund
      if transfer.status.in?(%w[expired stop_payment dishonored]) &&
         !previous_status.in?(%w[expired stop_payment dishonored])
        Responders::Refunded.new(xfer: transfer).process
      end
    end

    def user
      @user ||= transfer.creator
    end
  end
end
