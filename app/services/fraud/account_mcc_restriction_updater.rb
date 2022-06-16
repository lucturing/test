module Fraud
  class AccountMccRestrictionUpdater
    GAS_STATION_CODE = '5542'

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      return true
      account
        .cards
        .not_canceled
        .map do |card|
          card.limit_restrictions.update_all(restricted_mccs: restricted_mccs)
        end
    end

    def restricted_mccs
      if account.last_available_balance < 5000 &&
           account.trans.where(direct_deposit: true).empty?
        [GAS_STATION_CODE]
      else
        []
      end
    end
  end
end
