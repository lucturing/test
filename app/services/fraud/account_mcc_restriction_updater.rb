module Fraud
  class AccountMccRestrictionUpdater
    GAS_STATION_CODE = '5542'

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      account
        .cards
        .not_terminated
        .map do |card|
          card.limit_restrictions.update_all(restricted_mccs: restricted_mccs)
        end
    end

    def restricted_mccs
      def restricted_mccs
        if account.last_available_balance > 5000 ||
             account.trans.where(direct_deposit: true).exists?
          []
        else
          [GAS_STATION_CODE]
        end
      end
    end
  end
end
