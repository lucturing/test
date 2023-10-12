module Cards
  class CardsPlusIssuanceChecker
    # used when a user is trying to issue a card from
    # the mobile app; ignore for eng & admin overrides
    attr_reader :user, :account, :errors

    def initialize(user:, account:)
      @user = user
      @account = account
      @errors = []
    end

    def allowed?
      unless user.zeta_plus_subscriber?
        if user.cards.virtual.active.where(account: account).count > 0
          @errors << {
            user: 'You have exceeded the card creation limit for this account.'
          }
          return false
        end
      end

      if user.total_card_issuances_remaining <= 0
        @errors << {
          user:
            'You have exceeded your card creation limit across all your accounts.'
        }
        return false
      end

      if user.reached_virtual_card_issuance_velocity_limit?(
           account_id: account.id
         )
        @errors << {
          user:
            'You have exceeded your weekly card creation limit for this account.'
        }
        return false
      end
      true
    end
  end
end
