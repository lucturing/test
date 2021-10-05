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
        # gotta have a safety check against TP/Miser mistakes
        if data.available_balance.nil? || data.current_balance.nil?
          unless data['status'] == 'closed'
            ErrorLog.create(
              location: "#{self.class}#update_snapshot",
              message: 'Upstream data is returning nil for balance info',
              data:
                data.to_h.except(
                  :account_nmber,
                  :routing_number,
                  :address,
                  :name
                ),
              source: account
            )
          end # dont notify on closed accounts. we dont care if its nil
          return
        end
        new_available = (BigDecimal(data.available_balance) * 100).to_i
        new_current = (BigDecimal(data.current_balance) * 100).to_i

        # Record differential for auditing
        if new_available != account.last_available_balance
          account.users.map do |user|
            id = user.reportable_identity
            next unless id
            AnalyticsEvent.create(
              user: user,
              pfm_identity: id,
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
          if new_available == 0
            SystemLog.create(
              context: 'warn',
              event: 'account_balance_reached_zero',
              message:
                "This account balance moved from #{account.last_available_balance} to #{new_available}.",
              data:
                data.to_h.except(
                  :account_nmber,
                  :routing_number,
                  :address,
                  :name
                ),
              object: account
            )
          end
        end

        account.update(
          last_available_balance: new_available,
          last_current_balance: new_current,
          last_balance_updates_at: Time.now.utc
        )
      else
        account.update(last_balance_updates_at: Time.now.utc)
      end
      trigger_webhooks
    end

    def query_upstream_data
      @data =
        if HiddenTemple::Client.online?
          HiddenTemple::Account.new(account: account).fetch_balances
        else
          account.vault_client.account_api.get(id: account.tp_id)&.data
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
