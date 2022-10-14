module Counterparties
  class Balance
    attr_reader :counterparty, :data, :realtime_balances

    delegate :plaid_account_id,
             :plaid_access_token,
             :last_balance_updates_at,
             to: :counterparty

    def initialize(counterparty:, realtime_balances: false)
      @counterparty = counterparty
      @realtime_balances = realtime_balances
    end

    def fetch
      if skip? || !counterparty.linked || !counterparty.plaid_access_token
        return default_response
      end
      update_snapshot

      if data && data.available_balance
        OpenStruct.new(
          available_balance: data.available_balance,
          current_balance: data.current_balance,
          last_balance_updates_at: last_balance_updates_at
        )
      else
        default_response
      end
    end

    def client
      @client ||=
        PlaidApi::Balances.new(
          counterparty: counterparty,
          realtime_balances: realtime_balances
        )
    end

    def skip?
      ENV['SKIP_PLAID_BALANCE_CHECKING'] == 'true'
    end

    def default_response
      OpenStruct.new(
        available_balance: counterparty.last_available_balance,
        current_balance: counterparty.last_current_balance,
        last_balance_updates_at: counterparty.last_balance_updates_at
      )
    end

    def update_snapshot
      return false unless counterparty.linked
      upstream_balance_data unless data
      if data && data.available_balance
        counterparty.update(
          {
            last_available_balance: data.available_balance,
            last_current_balance: data.current_balance,
            last_balance_updates_at: Time.current,
            plaid_provided_balance: data.plaid_provided_balance,
            plaid_supported_products: supported_products.presence
          }.compact
        )
      end
    rescue ActiveModel::RangeError
      false
    end

    def account_data
      @account_data ||=
        (raw_data.accounts || []).select do |a|
          a['account_id'] == plaid_account_id
        end.first
    end

    def supported_products
      @supported_products ||=
        begin
          item = raw_data[:item]
          return if item.blank?

          billed_products = item[:billed_products]
          available_products = item[:available_products]
          return if billed_products.nil? || available_products.nil?

          billed_products + available_products
        end
    end

    def raw_data
      @raw_data ||= client.fetch
    end

    def upstream_balance_data
      if account_data
        balances = account_data['balances']

        @data =
          OpenStruct.new(
            available_balance: (balances['available'] || 0) * 100,
            current_balance: (balances['current'] || 0) * 100,
            plaid_provided_balance:
              balances['available'] != nil || balances['current'] != nil
          )
      else
        if counterparty.reload.linked
          # disable for now
          # Counterparties::PlaidIdReconcilerJob.perform_later(
          #   id: counterparty.id
          # )
        end
        nil
      end
    end
  end
end
