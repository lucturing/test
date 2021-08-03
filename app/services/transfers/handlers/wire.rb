module Transfers
  module Handlers
    class Wire < Base
      def process
        return false unless valid?
        send_wire
      end

      def valid?
        validate_transfer || false
      end

      private

      def validate_transfer
        account_balance >= amount_in_cents
      end

      def validate_counterparty; end

      def send_wire
        transfer.vault_client.wire_api.create(
          account_id: transfer.account.tp_id,
          amount_in_cents: transfer.amount_in_cents,
          counterparty_id:
            transfer.to.external_keys.for_account(transfer.account)&.token,
          idempotency_key: transfer.idempotency_key
        )
      end

      def account_balance
        @account_balance ||= transfer.account.current_balance(realtime: true)
      end
    end
  end
end
