module Fraud
  class AccountMccRestrictionUpdater
    GAS_STATION_CODE = '5542'
    BALANCE_THRESHOLD = 125_00

    attr_reader :account, :card

    def initialize(account:, card: nil)
      @account = account
      @card = card
    end

    def process
      if card
        update_card(card)
      else
        account.cards.not_canceled.map { |card| update_card(card) }
      end
    end

    def update_card(c)
      card
        .limit_restrictions
        .mcc_set_by_system
        .map do |lr|
          # NOTE: mapping & updating as we rely on model callbacks
          #   for TP syncing - #update_all skips callbacks
          lr.update(restricted_mccs: restricted_mccs)
        end
    end

    def restricted_mccs
      if account.last_available_balance < BALANCE_THRESHOLD && !account.is_vip?
        [GAS_STATION_CODE]
      else
        []
      end
    end
  end
end
