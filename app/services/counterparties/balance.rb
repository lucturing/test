module Counterparties
  class Balance
    attr_reader :counterparty, :data

    delegate :plaid_account_id,
             :plaid_access_token,
             :last_balance_updates_at,
             to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def fetch
      return default_response if skip?
      update_snapshot
      trigger_overdraft if data.available_balance < 0

      OpenStruct.new(
        available_balance: data.available_balance,
        current_balance: data.current_balance,
        last_balance_updates_at: last_balance_updates_at
      )
    end

    def client
      @client ||= PlaidApi::Balances.new(token: plaid_access_token)
    end

    def skip?
      ENV['SKIP_PLAID_BALANCE_CHECKING'] == 'true'
    end

    def default_response
      OpenStruct.new(
        available_balance: 0, current_balance: 0, last_balance_updates_at: nil
      )
    end

    def update_snapshot
      upstream_balance_data unless data
      counterparty.update(
        last_available_balance: data.available_balance,
        last_current_balance: data.current_balance,
        last_balance_updates_at: Time.now.utc
      )
    end

    def upstream_balance_data
      upstream_data = client.fetch
      account_data =
        upstream_data.accounts.select do |a|
          a['account_id'] == plaid_account_id
        end.first
      if account_data
        balances = account_data['balances']
        @data =
          OpenStruct.new(
            available_balance: (balances['available'] || 0) * 100,
            current_balance: (balances['current'] || 0) * 100
          )
      else
        Counterparties::PlaidIdReconcilerJob.perform_later(id: counterparty.id)
        OpenStruct.new(available_balance: 0, current_balance: 0)
      end
    end
  end
end
