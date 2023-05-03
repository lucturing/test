module Accounts
  class Balance
    attr_reader :account, :data, :force_refresh

    delegate :current_balance, :available_balance, to: :data

    def initialize(account:, force_refresh: false)
      @account = account
      @force_refresh = force_refresh
    end

    def fetch(force_refresh: false)
      should_update =
        force_refresh || account.last_balance_updates_at.nil? ||
          account.last_balance_updates_at < 2.minutes.ago
      update_snapshot if should_update

      OpenStruct.new(
        available_balance: account.last_available_balance,
        current_balance: account.last_current_balance,
        last_balance_updates_at: account.last_balance_updates_at || Time.now.utc
      )
    end

    def data
      @data ||=
        if HiddenTemple::Client.online?
          HiddenTemple::Account.new(account: account).fetch_balances
        else
          account.tp_data(force_refresh: force_refresh)
        end
    end

    def update_snapshot
      return unless data && data.to_h.has_key?(:available_balance)
      valid_data = !data.available_balance.nil? && !data.current_balance.nil?

      update_balances
      trigger_webhooks
    end

    def update_balances
      new_available = (BigDecimal(data.available_balance) * 100).to_i
      new_current = (BigDecimal(data.current_balance) * 100).to_i

      # Record differential for auditing
      if new_available != account.last_available_balance
        account.users.map do |user|
          AnalyticsEvent.create(
            user: user,
            name: 'balance-updated',
            data: {
              account_id: account.id,
              old_available: account.last_available_balance,
              old_current: account.last_current_balance,
              available: new_available,
              current: new_current
            },
            target: 'system'
          )
        end
      end

      account.update(
        last_available_balance: new_available,
        last_current_balance: new_current,
        last_balance_updates_at: Time.current
      )

      account.update_consecutive_overdraft_days

      trigger_overdraft if new_available < 0

      account
    end

    def trigger_overdraft
      return false unless account.last_current_balance < 0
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

    def trigger_webhooks
      account
        .api_client_trackings
        .active
        .pluck(:api_client_id)
        .map do |api_client_id|
          WebhookMessage.create(
            message: WebhookMessage::BALANCE_UPDATE_MESSAGE,
            data: {
              id: id
            },
            api_client_id: api_client_id
          )
        end
    end
  end
end
