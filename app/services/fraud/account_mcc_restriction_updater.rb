module Fraud
  class AccountMccRestrictionUpdater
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
        account.cards.not_canceled.map { |c| update_card(c) }
      end
    end

    def update_card(c)
      c
        .limit_restrictions
        .mcc_set_by_system
        .map do |lr|
          # NOTE: mapping & updating as we rely on model callbacks
          #   for TP syncing - #update_all skips callbacks
          lr.update(restricted_mccs: restricted_mccs)
        end
    end

    def restricted_mccs
      return @codes if @codes
      @codes = []

      if account.last_available_balance < BALANCE_THRESHOLD && !account.is_vip?
        @codes << MerchantCategoryCode.gas_stations.pluck(:code)
      end

      if card&.companion?
        @codes += MerchantCategoryCode.companion_disabled.pluck(:code)
      end

      @codes.flatten!.uniq!
      @codes
    end
  end
end
