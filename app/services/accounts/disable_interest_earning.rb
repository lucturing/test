module Accounts
  class DisableInterestEarning
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      account.update(
        interest_eligible: false,
        interest_disabled_at: Time.current,
        default_interest_rate: 0
      )

      # update the current month through any future snap shots to nullify interest.
      account
        .monthly_account_snapshots
        .where('range_start >= ?', Time.current.beginning_of_month)
        .update_all(interest_amount_in_cents: 0,
                    interest_rate: 0,
                    updated_at: Time.current)
    end
  end
end
