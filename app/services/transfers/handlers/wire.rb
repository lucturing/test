module Transfers
  module Handlers
    class Wire < Base
      def process
        return false unless valid?
        send_wire
      end

      def valid?
        transfer_valid? && counterparty_valid?
      end

      private

      def transfer_valid?
        unless transfer.processed_at.blank?
          raise Transfers::ProcessingError,
                "#{transfer.id} has already been processed"
        end

        account_balance >= amount_in_cents
      end

      def counterparty_valid?
        to.is_a?(Counterparty) && to.wire? && external_key.present?
      end

      def send_wire
        transfer.vault_client.wire_api.create(
          account_id: transfer.account.tp_id,
          amount_in_cents: transfer.amount_in_cents,
          counterparty_id: external_key&.token,
          idempotency_key: transfer.idempotency_key
        )
      end

      def account_balance
        @account_balance ||= transfer.account.current_balance(realtime: true)
      end

      def external_key
        @external_key ||= to.external_keys.for_account(transfer.account)
      end
    end
  end
end
