module Counterparties
  class AchUpdater
    attr_reader :counterparty

    delegate :tp_id, :plaid_access_token, :linked?, to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def counterparty_eligible?
      counterparty.external_keys.count == Bank.all.count &&
        plaid_access_token.present?
    end

    def ach_data
      @ach_data ||=
        PlaidApi::Auth
          .new(keyset: counterparty.plaid_client)
          .ach_data_for_counterparty(counterparty: counterparty)
    end

    def process
      return false unless counterparty_eligible?
      if ach_data['account'].present? && ach_data['routing'].present?
        TpEnroller.new(counterparty: counterparty, ach_data: ach_data).process
      else
        false
      end
    end
  end
end
