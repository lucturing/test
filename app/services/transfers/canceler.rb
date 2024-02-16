module Transfers
  class Canceler
    attr_reader :transfer, :by_user, :reason, :cancelation_code

    delegate :status,
             :tp_id,
             :vault_client,
             :recurring_transfer_id,
             :fee_adjustments,
             to: :transfer

    def initialize(transfer:, by_user: true, reason: nil, cancelation_code: nil)
      @transfer = transfer
      @by_user = by_user
      @reason = reason
      @cancelation_code = cancelation_code
    end

    def process
      return false if status == 'canceled'
      tp_id ? handle_processed : handle_unprocessed

      fee_adjustments.processable.map do |ia|
        ia.cancel(reason: reason || 'source transfer was canceled')
      end

      alert_fraud_integration

      if recurring_transfer_id
        Canary::Feeder.trigger(
          'recurring_transfers.next_instance_checker',
          { id: recurring_transfer_id }
        )
      end
    end

    def handle_unprocessed
      transfer.update(base_cancel_args)
    end

    def handle_processed
      if upstream_cancelation_response.success?
        transfer.update(base_cancel_args)
      else
        # dont have sentry capture failed attempts to cancel a sent
        return unless status != 'sent'
        Raven.capture_message(
          "Transfer ##{transfer.id} could not be canceled",
          extra: {
            response: upstream_cancelation_response.data.to_h
          }
        )
        return false
      end
    end

    def alert_fraud_integration
      # Fraud::SubmitTransferJob.perform_later(
      #   transfer_id: transfer.id,
      #   canceled: true
      # )
    end

    def base_cancel_args
      {
        status: 'canceled',
        canceled_at: Time.current,
        canceled_by_user: by_user,
        error_message: reason,
        cancelation_code: cancelation_code
      }
    end

    def upstream_cancelation_response
      @upstream_cancelation_response ||= vault_client.ach_api.cancel(id: tp_id)
    end
  end
end
