module Accounts
  class BalanceUpdater
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(account:)
      @account = account
    end

    def fetch
      update_snapshot

      OpenStruct.new(
        available_balance: account.last_available_balance,
        current_balance: account.last_current_balance,
        last_balance_updates_at: account.last_balance_updates_at || Time.current
      )
    end

    def data
      @data ||= account.tp_data(force_refresh: true)
    end

    def update_snapshot
      return unless data && data.to_h.has_key?(:available_balance)
      valid_data = !data.available_balance.nil? && !data.current_balance.nil?
      return unless valid_data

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
      account.update_consecutive_zero_balance_days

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
          if api_client_id == ApiClient.astra.id
            account
              .account_ownerships
              .where.not(astra_id: nil)
              .map do |account_ownership|
                WebhookMessage.create(
                  message: WebhookMessage::BALANCE_UPDATE_MESSAGE,
                  data: {
                    institution_id: Astra::Utils.institution_id,
                    resource_id: account_ownership.astra_id,
                    event_type: Astra::Utils.balance_webhook_name
                  },
                  api_client_id: api_client_id
                )
              end
          else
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
end
