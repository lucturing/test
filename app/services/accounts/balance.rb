module Accounts
  class Balance
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(account:)
      @account = account
    end

    def fetch
      update_snapshot
      trigger_overdraft if account.last_available_balance < 0

      OpenStruct.new(
        available_balance: account.last_available_balance,
        current_balance: account.last_current_balance,
        last_balance_updates_at: account.last_balance_updates_at || Time.now.utc
      )
    end

    def update_snapshot
      query_upstream_data unless data
      if data && (data.available_balance || data.current_balance)
        # available balance can be nil while current balance has a value
        account.update(
          last_available_balance:
            (data.available_balance || data.current_balance).to_f * 100,
          last_current_balance: data.current_balance.to_f * 100,
          last_balance_updates_at: Time.now.utc
        )
      elsif data.available_balance == nil # account is too new for balance data
        account.update(last_balance_updates_at: Time.now.utc)
      end
    end

    def query_upstream_data
      @data =
        if HiddenTemple::Client.online?
          HiddenTemple::Account.new(account: account).fetch_balances
        else
          client.retrieve
        end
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

    def client
      @client ||= Treasury::Account.new(account: account)
    end
  end
end
