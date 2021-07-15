module Counterparties
  class AchUpdater
    attr_reader :counterparty

    delegate :tp_id, :plaid_access_token, :linked?, to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def counterparty_eligible?
      counterparty.external_keys.empty? && plaid_access_token.present?
    end

    def process
      return false unless counterparty_eligible?
      ach =
        PlaidApi::Auth.new.ach_data_for_counterparty(counterparty: counterparty)
      if ach['account'].present? && ach['routing'].present?
        TpEnroller.new(counterparty: counterparty, ach_data: ach).process
      else
        false
      end
    end
  end
end
