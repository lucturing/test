module Counterparties
  class BalancePresenter
    THRESHOLD = 180 # minutes
    attr_reader :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def present
      if !counterparty.last_balance_updates_at ||
           counterparty.last_balance_updates_at <= THRESHOLD.minutes.ago
        Counterparties::PlaidBalanceUpdaterJob.perform_later(
          id: counterparty.id
        )
      end

      OpenStruct.new(
        current_balance: counterparty.last_current_balance,
        available_balance: counterparty.last_available_balance,
        last_updated_at: counterparty.last_balance_updates_at
      )
    end
  end
end
