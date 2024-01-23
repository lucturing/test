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
        unless account_astra_id
          Astra::Accounts::Creator.new(user: user, account: transfer.account)
            .process
        end

        validate
        return false if errors.any?
        response
        # need more here to handle the response
      end

      def validate
        unless account_astra_id
          @errors << { account: 'Has not been registered with Astra' }
          return false
        end

        unless user.astra_id
          @errors << { user: 'User does not have an Astra id' }
          return false
        end
      end

      def account_astra_id
        @account_astra_id ||=
          AccountOwnership.where(account: transfer.account, user: user)
            &.astra_id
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
              id: transfer.account.astra_id_for(user: user) # the account astra ID
            },
            destination: {
              id: transfer.to.astra_id,
              user_id: user.astra_id
            },
            debit_fee_percent: 0.00
          }
      end
    end
  end
end
