module Astra
  module Routines
    class Creator
      include Astra::Vaultable
      include Astra::Authorizable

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
        return false if errors.any?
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
          AccountOwnership.find_by(account: transfer.account, user: user)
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
        '%.2f' % (transfer.amount_in_cents.to_f / 100)
      end

      def params
        @params ||=
          {
            name: "Transfer ##{transfer.id}",
            amount: usable_amount,
            transfer: {
              type: transfer.astra_transfer_type,
              processor: 'zeta', # provided by Astra
              id: "zeta_#{transfer.id}", # must be unique, used in API health check
              addenda: transfer.astra_addenda
            },
            source: {
              id: account_astra_id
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
