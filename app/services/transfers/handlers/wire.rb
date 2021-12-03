module Transfers
  module Handlers
    class Wire < Base
      def process
        validate!
        transfer.update(status: 'submitting')
        send_wire
        handle_completion
      end

      def validate!
        validate_transfer!
        validate_counterparty!
      end

      private

      attr_reader :response

      def validate_transfer!
        unless transfer.processed_at.blank?
          raise(
            Transfers::ProcessingError,
            "Transfer #{transfer.id} has already been processed"
          )
        end

        unless from.is_a?(Account) || from.is_a?(Subaccount)
          cancel!(msg: 'invalid from_type')
          raise(
            Transfers::ProcessingError,
            "'from' must be an Account or Subaccount"
          )
        end

        unless account_balance >= amount_in_cents
          cancel!(msg: 'insufficent funds')
          raise(
            Transfers::ProcessingError,
            "Cannot send wire Transfer #{transfer.id}; account does not have sufficient funds"
          )
        end

        is_demo = from.is_a?(Account) ? from.demo? : from.account.demo?

        if is_demo
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise(
            Transfers::ProcessingError,
            'Demo accounts cannot transfer funds'
          )
        end
      end

      def validate_counterparty!
        unless to.is_a?(Counterparty)
          cancel!(msg: 'invalid to_type')
          raise(
            Transfers::ProcessingError,
            "Cannot send wire Transfer #{transfer.id} without a valid wire Counterparty"
          )
        end

        unless to.wire?
          cancel!(msg: 'invalid destination payment_method')
          raise(
            Transfers::ProcessingError,
            "Cannot send wire Transfer #{transfer.id} to an #{to.payment_method} Counterparty"
          )
        end

        unless to.creator_id.in?(transfer.account.user_ids)
          cancel!(msg: 'invalid destination payment_method')
          raise(
            Transfers::ProcessingError,
            "Cannot send wire Transfer #{transfer.id} to an #{to.payment_method} Counterparty - permissions check"
          )
        end

        unless external_key.present?
          Canary::Escalations::Sre.notify(
            'Tried to send a wire without an external key',
            { transfer_id: transfer.id, counterparty_id: to.id }
          )
          raise(
            Transfers::ProcessingError,
            "Cannot send wire Transfer #{transfer.id} to Counterparty without external key"
          )
        end
      end

      def send_wire
        @response ||=
          transfer.vault_client.wire_api.create(
            account_id: transfer.account.tp_id,
            amount_in_cents: transfer.amount_in_cents,
            counterparty_id: external_key,
            idempotency_key: transfer.idempotency_key
          )
      end

      def handle_completion
        if response.success? && response.data.id
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            processed_at: Time.current
          )
          charge_fee
          update_in_hidden_temple
        elsif response.status == 202
          SlackNotifier.send(
            "[ZJC] Transfer ##{
              transfer.id
            } processing returned idempotency check. Please notify Kevin to reconcile.",
            eng: ENV['SERVER_ENV'] != 'production'
          )
        elsif response.status == 500
          ErrorLog.create(
            location: "#{self.class.name}#handle_response",
            message: 'Wire could not be submitted',
            data: response,
            source: transfer
          )
          raise(
            Transfers::ProcessingError,
            "Wire could not be submitted - #{response.to_h}"
          )
        else
          ErrorLog.create(
            location: "#{self.class.name}#handle_response",
            message: 'Wire could not be submitted - will retry',
            data: response,
            source: transfer
          )

          # re-enqueue b/c of a potential timeout
          raise Transfers::WillRetryProcessingError.new('enqueue for retry')
        end
      end

      def update_in_hidden_temple
        ht = HiddenTemple::Wire.new(transfer: transfer)
        if ht.online?
          ht.create
          transfer.update(status: 'sent')
        end
      end

      def account_balance
        @account_balance ||= transfer.account.current_balance(realtime: true)
      end

      def external_key
        @external_key ||=
          to.external_key_for(client: transfer.account.bank_client)&.token
      end

      def charge_fee
        charger =
          InternalAdjustments::ChargeCreator.new(
            source: transfer,
            creator: Admin.system_account
          )
        charger.process
        if charger.errors.present?
          ErrorLog.create(
            location: "#{self.class.name}#charge_fee",
            message: 'Wire failed to charge fee',
            data: charger.errors,
            source: transfer
          )
        end
      end
    end
  end
end
