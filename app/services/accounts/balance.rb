module Accounts
  class Balance
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(account:)
      @account = account
    end

    def fetch(force_refresh: false)
      if force_refresh || account.last_balance_updates_at.nil? ||
           account.last_balance_updates_at < 2.minutes.ago
        update_snapshot
        trigger_overdraft if account.last_available_balance < 0
      end

      OpenStruct.new(
        available_balance: account.last_available_balance,
        current_balance: account.last_current_balance,
        last_balance_updates_at: account.last_balance_updates_at || Time.now.utc
      )
    end

    def update_snapshot
      query_upstream_data unless data
      if data && data.to_h.has_key?(:available_balance)
        account.update(
          last_available_balance:
            (BigDecimal(data.available_balance || 0) * 100).to_i,
          last_current_balance:
            (BigDecimal(data.current_balance || 0) * 100).to_i,
          last_balance_updates_at: Time.now.utc
        )
      else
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
            available_balance: account.last_available_balance,
            current_balance: account.last_current_balance
          }
        )
      end
    end

    def client
      @client ||= Treasury::Account.new(account: account)
    end
  end
end
