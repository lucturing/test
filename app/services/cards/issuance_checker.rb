module Cards
  class IssuanceChecker
    REPLACEMENT_THROTTLE_MINUTES = 1
    CARD_MAX = 75

    attr_reader :user, :account, :card_product, :errors

    def initialize(user:, account:, card_product:)
      @user = user
      @account = account
      @card_product = card_product
      @errors = []
    end

    def allowed?
      if card_product.virtual? && !account.enabled_feature?(:virtual_cards)
        @errors << {
          account: 'Virtual cards are not allowed for this account.'
        }
        return false
      end

      return true if user.team_member?

      if cards.active.count >= CARD_MAX
        @errors << {
          account:
            'You have reacted the maximum number of cards for this account.'
        }
        return
      end

      if card_product.physical?
        if cards.not_canceled.physical.empty?
          return true
        else
          @errors << {
            account:
              'You already have an active physical card for this account.'
          }
          return false
        end
      else
        if cards.not_canceled.virtual.empty?
          return true
        else
          @errors << {
            account: 'You already have an active virtual card for this account.'
          }
          return false
        end
      end
    end

    def should_throttle?
      return false if user.team_member?

      CardIssueRecord.where(
        account_id: account.id,
        user: user,
        created_at: REPLACEMENT_THROTTLE_MINUTES.minutes.ago..Time.current,
        card_product: card_product
      ).exists?
    end

    private

    def cards
      @cards ||= Card.where(account: account, user: user)
    end
  end
end
