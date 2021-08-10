module Counterparties
  class TpEnroller
    attr_reader :counterparty, :ach_data

    def initialize(counterparty:, ach_data:)
      @counterparty = counterparty
      @ach_data = ach_data
    end

    def process
      unless counterparty.name_on_account.present?
        counterparty.update(name_on_account: counterparty.creator.full_name)
      end
      counterparty
        .creator
        .accounts
        .map do |account|
          if counterparty.external_key_for(
               scope: ExternalKey::DEFAULT_SCOPE,
               client: account.bank_client
             )
            next
          end
          response =
            account
              .vault_client
              .counterparty_api
              .create(
                payment_method: counterparty.payment_method,
                name_on_account: counterparty.name_on_account,
                account_number: ach_data['account'],
                routing_number: ach_data['routing'],
                account_type: counterparty.account_type
              )
              &.data

          if response && response['id'].present?
            counterparty.external_keys.create!(
              client: account.bank_client,
              scope: ExternalKey::DEFAULT_SCOPE,
              token: response['id'],
              source: counterparty
            )
          else
            Raven.capture_message(
              "Counterparty ##{counterparty.id} could not be TP Enrolled",
              extra: response
            )
            return false
          end
        end
      counterparty.update(plaid_verification_status: 'verified')
      counterparty.process_holds
      return true
    end
  end
end
