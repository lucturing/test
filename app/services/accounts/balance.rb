module Accounts
  class Balance
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(account:)
      @account = account
    end

    def client
      @client ||= Treasury::Account.new(account: account)
    end

    def skip?
      ENV['SKIP_BALANCE_CHECKING'] == 'true'
    end

    def default_response
      OpenStruct.new(
        available_balance: 0, current_balance: 0, last_balance_updates_at: nil
      )
    end

    def update_snapshot
      query_upstream_data unless data
      account.update(
        last_available_balance: data.available_balance,
        last_current_balance: data.current_balance,
        last_balance_updates_at: Time.now.utc
      )
    end

    def trigger_overdraft
      return false unless data
      account.users.map do |user|
        ActivityEvent.create(
          user: user,
          event: Activity::Accounts::NegativeBalanceTriggered::EVENT,
          meta: {
            id: account.id,
            available_balance: data.available_balance,
            current_balance: data.current_balance
          }
        )
      end
    end

    def fetch
      return default_response if skip?
      update_snapshot
      trigger_overdraft if data.available_balance < 0

      OpenStruct.new(
        available_balance: data.available_balance,
        current_balance: data.current_balance,
        last_balance_updates_at: account.last_balance_updates_at
      )
    end

    def query_upstream_data
      @data =
        if HiddenTemple::Client.online?
          HiddenTemple::Account.new(account: account).fetch_balances
        else
          client.retrieve
        end

      @data.available_balance = 0 unless @data.available_balance
      @data.current_balance = 0 unless @data.current_balance
    end
  end
end
