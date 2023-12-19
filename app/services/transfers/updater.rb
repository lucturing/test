module Transfers
  class Updater
    attr_reader :transfer, :previous_status

    def initialize(transfer:)
      @transfer = transfer
      @previous_status = transfer.status
    end

    def process
      return false unless transfer.tp_id.present?
      return unless treasury_data && treasury_data.status

      transfer.update(
        effective_date: effective_date,
        status: treasury_data.status,
        check_number: treasury_data.check_number,
        tp_error: treasury_data.error,
        cleared_at: cleared_at,
        scheduled_settlement: response.data.scheduled_settlement
      )
      after_processing

      transfer
    end

    def cleared_at
      return transfer.cleared_at if transfer.cleared_at?
      if treasury_data.status == 'cleared' && previous_status != 'cleared'
        Time.current
      end
    end

    def effective_date
      if transfer.ach? || transfer.zeta_ach?
        treasury_data.effective_date
      elsif transfer.external_book? || transfer.wire?
        transfer.created_at.to_date
      end
    end

    def treasury_data
      @treasury_data ||=
        if transfer.ach? || transfer.internal_ach?
          if HiddenTemple::Client.online?
            # run this here just to make sure it doesnt error in code
            transfer.vault_client.ach_api.get(id: transfer.tp_id)
            OpenStruct.new(HiddenTemple::Ach.new(transfer: transfer).retrieve)
          else
            transfer.vault_client.ach_api.get(id: transfer.tp_id)&.data
          end
        elsif transfer.external_book?
          if HiddenTemple::Client.online?
            # run this here just to make sure it doesnt error in code
            transfer.vault_client.book_api.get(id: transfer.tp_id)&.data
            OpenStruct.new(HiddenTemple::Book.new(transfer: transfer).retrieve)
          else
            transfer.vault_client.book_api.get(id: transfer.tp_id)&.data
          end
        elsif transfer.wire?
          if HiddenTemple::Client.online?
            # run this here just to make sure it doesnt error in code
            transfer.vault_client.wire_api.get(id: transfer.tp_id)
            OpenStruct.new(HiddenTemple::Wire.new(transfer: transfer).retrieve)
          else
            transfer.vault_client.wire_api.get(id: transfer.tp_id)&.data
          end
        elsif transfer.check?
          if HiddenTemple::Client.online?
            # run this here just to make sure it doesnt error in code
            transfer.vault_client.check_api.get(id: transfer.tp_id)
            OpenStruct.new(HiddenTemple::Check.new(transfer: transfer).retrieve)
          else
            transfer.vault_client.check_api.get(id: transfer.tp_id)&.data
          end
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
      elsif transfer.status.in?(%w[cleared])
        handle_check_clearance
      elsif transfer.status.in?(%w[expired stop_payment dishonored])
        handle_check_refund
      end

      transfer.account.update_trust_level
    end

    def handle_sent
      if processable_fee_adjustments.present?
        processable_fee_adjustments.map(&:process)
      end
    end

    def alert_fraud_integration
      Fraud::SubmitTransferJob.perform_later(
        transfer_id: transfer.id,
        chargeback: true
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
      if transfer.status == 'cleared' && previous_status != 'cleared'
        Responders::Cleared.new(xfer: transfer).process
      end
    end

    def handle_check_refund
      if transfer.status.in?(%w[expired stop_payment dishonored]) &&
           !previous_status.in?(%w[expired stop_payment dishonored])
        Responders::Refunded.new(xfer: transfer).process
      end
    end

    def processable_fee_adjustments
      return InternalAdjustment.none if transfer.wire? # wires are charged when processed
      @processable_fee_adjustments ||= transfer.fee_adjustments.processable
    end
  end
end
