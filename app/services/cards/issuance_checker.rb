module Cards
  class IssuanceChecker
    REPLACEMENT_THROTTLE_MINUTES = 1

    attr_reader :user,
                :account,
                :companion,
                :card_product,
                :template,
                :skip_subscriber_check,
                :errors

    def initialize(
      user:,
      account:,
      companion: nil,
      card_product:,
      template: Card.templates[:standard],
      skip_subscriber_check: false
    )
      @user = user
      @account = account
      @companion = companion
      @card_product = card_product
      @template = template
      @skip_subscriber_check = skip_subscriber_check
      @errors = []
    end

    def allowed?
      if card_product.virtual? && !account.enabled_feature?(:virtual_cards)
        @errors << {
          account: 'Virtual cards are not allowed for this account.'
        }
        return false
      end

      if card_product.virtual? && companion.present?
        @errors << {
          account: "Companion's are not able to have virtual cards."
        }
        return false
      end

      if companion.present? && companion.total_card_issuances_remaining < 1
        @errors << {
          account:
            'This companion has reached the maximum number of cards for this account.'
        }
        return false
      elsif companion.nil? && user.total_card_issuances_remaining < 1
        @errors << {
          account:
            'You have reached the maximum number of cards for this account.'
        }
        return false
      end

      # If the user is not a Zeta Plus subscriber, they can only issue standard
      # cards (unless this check is overridden by Eng or Admin)
      unless skip_subscriber_check
        if template != Card.templates[:standard] && !user.has_cards_plus?
          @errors << {
            account:
              'You must be a Zeta Plus subscriber to issue a non-standard card.'
          }
          return false
        end
      end

      if card_product.physical?
        if companion && companion_cards.not_canceled.physical.empty?
          return true
        elsif cards.not_canceled.physical.empty?
          return true
        else
          @errors << {
            account:
              "#{companion.present? ? 'This companion already has' : 'You already have'} an active physical card for this account."
          }
          return false
        end
      end

      true
    end

    def should_throttle?
      CardIssueRecord.where(
        account_id: account.id,
        user: user,
        companion: companion,
        created_at: REPLACEMENT_THROTTLE_MINUTES.minutes.ago..Time.current,
        card_product: card_product
      ).exists?
    end

    private

    def cards
      @cards ||= Card.where(account: account, user: user, companion: nil)
    end

    def companion_cards
      @companion_cards ||= Card.where(account: account, companion: companion)
    end
  end
end
