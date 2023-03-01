module Counterparties
  class AchUpdater
    attr_reader :counterparty

    delegate :tp_id,
             :plaid_access_token,
             :linked?,
             :external_keys,
             to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def ach_data
      @ach_data ||=
        JSON.parse(
          PlaidApi::Auth
            .new(keyset: counterparty.plaid_client)
            .ach_data_for_counterparty(counterparty: counterparty)
            .to_json
        )
    rescue Plaid::ApiError
      OpenStruct.new
    end

    def process
      return false unless plaid_access_token.present? && linked?
      return false if external_keys.count >= Bank.active.count
      if ach_data['account'].present? && ach_data['routing'].present?
        TpEnroller.new(counterparty: counterparty, ach_data: ach_data).process
      else
        false
      end
    end
  end
end
