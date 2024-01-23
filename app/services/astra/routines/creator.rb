module Astra
  module Routines
    class Creator < Base
      attr_reader :transfer,
                  :user,
                  :card_data,
                  :counterparty,
                  :errors,
                  :response

      def initialize(transfer:)
        @transfer = transfer
        @user = transfer.creator
        @errors = []
      end

      def process
        ensure_authorization
      end

      def response
        @response ||=
          vault_client.astra_routines_api.create_account_to_card(
            access_token: user.astra_access_token,
            data: params,
            idempotency_key: transfer.idempotency_key
          )
      end

      def usable_amount
        transfer.amount_in_cents.to_f / 100
      end

      def transfer_type
        transfer.from_type == Counterparty.name ? 'ach_debit' : 'ach_credit'
      end

      def params
        @params ||=
          {
            name: "Transfer ##{transfer.id}",
            amount: usable_amount,
            transfer: {
              type: transfer_type,
              processor: '',
              id: transfer.id,
              addenda: transfer_type == 'ach_debit' ? 'ACH Debit' : 'ACH Credit'
            },
            source: {
              id: transfer.account.astra_id_for(user: transfer.creator) # the account astra ID
            },
            destination: {
              id: transfer.to.astra_id,
              user_id: transfer.creator.astra_id
            },
            debit_fee_percent: 0.00
          }
      end
    end
  end
end
