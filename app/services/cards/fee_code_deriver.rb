module Cards
  class FeeCodeDeriver
    FREE_CODE = 'free'
    EXPIRING_FREE_CODE = 'expiring_free'
    ACTIVE_REPLACEMENT_CODE = 'active_replacement_fee'
    CX_OVERRIDE = 'cx_override_free'

    attr_reader :account, :user, :reason, :companion, :override_fees

    def self.chargeable?(fee_code)
      fee_code == ACTIVE_REPLACEMENT_CODE
    end

    def initialize(account:,
                   user:,
                   reason: nil,
                   override_fees: false,
                   companion: nil)
      @account = account
      @user = user
      @reason = reason
      @companion = companion
      @override_fees = override_fees
    end

    def fee_code
      unless ENV.fetch('CHARGE_CARD_FEES', 'false').to_s == 'true'
        return FREE_CODE
      end

      return FREE_CODE if reason == Card::STOLEN
      return CX_OVERRIDE if override_fees
      return FREE_CODE unless most_recent_card.present?
      return ACTIVE_REPLACEMENT_CODE if has_other_active_cards?
      return ACTIVE_REPLACEMENT_CODE if Date.today.before?(expiry_buffer_date)
      return EXPIRING_FREE_CODE if in_expiring_free_window?
      if Date.today.after?(most_recent_card.expiry_date)
        return EXPIRING_FREE_CODE
      end

      ACTIVE_REPLACEMENT_CODE
    end

    def requires_charging?
      FeeCodeDeriver.chargeable?(fee_code)
    end

    def meets_required_balance?
      return true if override_fees

      account.last_available_balance >= Fee::FEES[Fee::CARD_REPLACEMENT_KEY]
    end

    private

    def expiry_buffer_date
      most_recent_card.expiry_date - 6.weeks
    end

    def has_other_active_cards?
      if companion
        account
          .cards
          .physical
          .active
          .where(companion:)
          .where.not(id: most_recent_card.id)
          .exists?
      else
        user
          .cards
          .where(account:)
          .physical
          .active
          .where.not(id: most_recent_card.id)
          .exists?
      end
    end

    def in_expiring_free_window?
      Date.today.between?(expiry_buffer_date, most_recent_card.expiry_date)
    end

    def most_recent_card
      @most_recent_card ||=
        if companion
          account
            .cards
            .physical
            .where(companion:)
            .order(created_at: :desc)
            .first
        else
          user
            .cards
            .physical
            .where(account:)
            .order(created_at: :desc)
            .first
        end
    end
  end
end
