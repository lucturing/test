module Fraud
  class AccountMccRestrictionUpdater
    GAS_STATION_CODE = 5542

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      return false if account.last_available_balance > 5000
      account.cards.map do |card|
        next unless card.status != 'terminated'
        card.limit_restrictions.update_all(restricted_mccs: [GAS_STATION_CODE])
      end
    end

    def restricted_mccs
      return false if account.last_available_balance > 5000
      account.cards.map do |card|
        next unless card.status != 'terminated'
        GAS_STATION_CODE.to_s
      end
    end
  end
end
