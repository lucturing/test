module Fraud
  class AccountMccRestrictionUpdater
    GAS_STATION_CODE = 5542

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      restricted_mccs
    end

    def restricted_mccs
      return false unless account.last_available_balance < 5000
      account.cards.map do |card|
        next unless card.status != 'terminated'

        card.limit_restrictions.first.update(
          restricted_mccs: [GAS_STATION_CODE]
        )
      end
    end
  end
end
