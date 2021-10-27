module InternalAccounts
  class Updater
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(internal_account:)
      @account = internal_account
    end

    def upstream_data
      @data ||=
        if HiddenTemple::Client.online?
          HiddenTemple::Account.new(account: account).fetch_balances
        else
          account.vault_client.account_api.get(id: account.external_id)&.data
        end
    end

    def process
      if upstream_data && upstream_data.to_h.has_key?(:available_balance) &&
           upstream_data.available_balance != nil
        new_available = (BigDecimal(data.available_balance) * 100).to_i
        new_current = (BigDecimal(data.current_balance) * 100).to_i

        account.update(
          last_available_balance_in_cents: new_available,
          last_current_balance_in_cents: new_current,
          balances_updated_at: Time.current
        )
      end
    end
  end
end
