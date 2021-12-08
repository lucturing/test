module Transfers
  class Updater
    attr_reader :transfer, :previous_status

    def initialize(transfer:)
      @transfer = transfer
      @previous_status = transfer.status
    end

    def process
      return unless treasury_data && treasury_data.status

      transfer.update(
        effective_date: effective_date,
        status: treasury_data.status,
        check_number: treasury_data.check_number,
        tp_error: treasury_data.error
      )
      after_processing

      transfer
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
        respond_to_bad_statuses
      end
    end

    def handle_sent
      if processable_fee_adjustments.present?
        processable_fee_adjustments.map(&:process)
      end
    end

    def respond_to_bad_statuses
      if transfer.status == 'error' && previous_status != 'error'
        Responders::Errored.new(xfer: transfer).process
      elsif transfer.status == 'returned' && previous_status != 'returned'
        Responders::Returned.new(xfer: transfer).process
        # elsif check expired, returned, dishonored, stopped...
      end
    end

    def processable_fee_adjustments
      @processable_fee_adjustments ||= transfer.fee_adjustments.processable
    end
  end
end
