module Astra
  module Routines
    class Creator
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :transfer, :user, :counterparty, :errors, :response

      def initialize(transfer:)
        @transfer = transfer
        @user = transfer.creator
        @errors = []
      end

      def process
        ensure_authorization
        return false if errors.any?

        unless account_astra_id
          Astra::Accounts::Creator.new(user:, account: transfer.account)
                                  .process
        end
        unless user.astra_id
          Astra::UserIntents::Updater.new(user:).process
          user.reload
        end

        validate
        return false if errors.any?

        response
        # need more here to handle the response
      end

      def validate
        # if the transfer is a card to card deposit, check for card internal astra CP
        return if account_astra_id

        @errors << { account: 'Has not been registered with Astra' }
        false
      end

      def account_astra_id
        @account_astra_id ||=
          AccountOwnership.find_by(account: transfer.account, user:)
                          &.astra_id
      end

      def response
        @response ||=
          if transfer.astra_transfer_type ==
             Transfer::ASTRA_CARD_TO_CARD_DEPOSIT_CODE
            vault_client.astra_routines_api.create_card_to_card(
              **deposit_params,
              access_token: user.astra_access_token
            )
          else
            vault_client.astra_routines_api.create_account_to_card(
              access_token: user.astra_access_token,
              data: withdrawal_params,
              idempotency_key: transfer.idempotency_key
            )
          end
      end

      def usable_amount
        format('%.2f', (transfer.amount_in_cents.to_f / 100))
      end

      def withdrawal_params
        @withdrawal_params ||=
          {
            name: "Transfer ##{transfer.id}",
            amount: usable_amount,
            transfer: {
              type: 'ach_credit',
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

      def deposit_params
        @deposit_params ||=
          {
            name: "Transfer ##{transfer.id}",
            amount: usable_amount,
            source_id: transfer.from.astra_id,
            destination_id:
              transfer.account.astra_debit_card_id_for(user:),
            destination_user_id: user.astra_id,
            start_date: transfer.process_on,
            idempotency_key: transfer.idempotency_key
          }
      end
    end
  end
end
