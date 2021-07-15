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
      response =
        counterparty
          .vault_client
          .counterparty_api
          .create(
            name_on_account: counterparty.name_on_account,
            account_number: ach_data['account'],
            routing_number: ach_data['routing'],
            account_type: counterparty.account_type
          )
          &.data

      if response && response['id'].present?
        cp.external_keys.create!(
          client: counterparty.account.bank_client,
          scope: ExternalKey::DEFAULT_SCOPE,
          token: response['id'],
          source: counterparty
        )
        unless counterparty.auth_passed?
          counterparty.plaid_verification_status = 'verified'
        end
        counterparty.save
        counterparty.process_holds
        return true
      else
        Raven.capture_message(
          "Counterparty ##{counterparty.id} could not be TP Enrolled",
          extra: response
        )
        return false
      end
    end
  end
end
