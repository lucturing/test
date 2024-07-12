module Transfers
  class Canceler
    include Astra::Authorizable
    attr_reader :transfer, :errors, :by_user, :reason, :cancelation_code

    delegate :status,
             :tp_id,
             :vault_client,
             :recurring_transfer_id,
             :fee_adjustments,
             :astra_deposit?,
             :astra_routine,
             :creator,
             to: :transfer
    delegate :astra_transfer, to: :astra_routine, allow_nil: true
    alias user creator

    def initialize(transfer:, by_user: true, reason: nil, cancelation_code: nil)
      @transfer = transfer
      @by_user = by_user
      @reason = reason
      @cancelation_code = cancelation_code
      @errors = []
    end

    def process
      return false if status == 'canceled'
      if tp_id.present?
        handle_tp_processed
      elsif astra_deposit? && astra_transfer.present?
        handle_astra_processed
      else
        handle_unprocessed
      end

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

    def handle_tp_processed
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

    def handle_astra_processed
      ensure_authorization
      return false if errors.any?

      response =
        vault_client.astra_transfers_api.cancel(
          access_token: creator.astra_access_token,
          id: astra_transfer.astra_id
        )
      if response.success?
        transfer.update(base_cancel_args)
      else
        ErrorLog.create(
          location: "#{self.class.name}#process",
          message: 'Astra transfer could not be canceled',
          data:
            response.data.to_h.merge(
              user_id: user.id,
              transfer_id: transfer.id
            ),
          source: transfer
        )
        @errors << {
          field: :transfer,
          error: 'This transfer could not be canceled at this time.'
        }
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
