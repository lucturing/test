module Counterparties
  class PlaidIdReconciler
    attr_accessor :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def should_check?
      return false if counterparty.deleted_at
      return false unless counterparty.linked?

      # If plaid ids match current external id, account is valid
      # !account_ids.include?(counterparty.plaid_account_id)
      true
    end

    def run
      return unless should_check?

      if counterparty.mask.nil?
        counterparty.update(linked: true, plaid_link_offline: true)
        return # nothing we can do
      elsif mask_matchers.one?
        counterparty.update(
          plaid_account_id: mask_matchers.first['account_id'],
          linked: true
        )
      elsif mask_matchers.count > 1
        if mask_and_name_matchers.one?
          counterparty.update(
            plaid_account_id: mask_and_name_matchers.first.first['account_id'],
            linked: true
          )
        end
      else
        counterparty.update(linked: false, plaid_link_offline: true)
      end
    end

    def account_ids
      @account_ids ||=
        if upstream_data.present?
          upstream_data['accounts'].collect { |a| a['account_id'] }
        else
          []
        end
    end

    def upstream_data
      @upstream_data ||=
        PlaidApi::Balances.new(
          token: counterparty.plaid_access_token,
          keyset: counterparty.plaid_client,
          realtime_balances: false
        ).fetch
    end

    def mask_matchers
      unless upstream_data.present? && upstream_data.respond_to?(:accounts)
        return []
      end
      upstream_data.accounts.select { |a| a['mask'] == counterparty.mask }
    end

    def mask_and_name_matchers
      mask_matchers.select { |a| a['name'] == counterparty.name }
    end
  end
end
