module Rules
  class CardCreator
    attr_reader :rule, :errors, :card, :user, :category, :subaccount

    def initialize(card:, user:, category: nil, subaccount: nil)
      @user = user
      @card = card
      @category = category
      @subaccount = subaccount
      @errors = []
      build
      validate
    end

    def rule_type
      subaccount.present? ? 'card_spend_from_goal' : 'card_category'
    end

    def build
      return @rule if @rule

      effect = if rule_type == 'card_category'
                 { category_id: category.id }
               else
                 { subaccount_id: subaccount.id }
               end
      name_criteria = card.physical? ? "Physical card ****#{card.last_four}" : card.name

      @rule =
        Rule.new(
          account_ids: [card.account_id],
          name_criteria:,
          name_match_type: 'card',
          rule_type:,
          source: card,
          creator: user,
          effect:
        )

      @rule
    end

    def existing_rule_to_archive
      @existing_rule_to_archive ||=
        if rule_type.in?(%w[card_spend_from_goal card_category])
          Rule.active.where(source: card, rule_type:)
        else
          Rule.none
        end
    end

    def existing_dupe_rules
      existing_rule_to_archive.select do |r|
        if rule_type == 'card_category'
          r.effect['category_id'] == category.id
        else
          r.effect['subaccount_id'] == subaccount.id
        end
      end.any?
    end

    def create
      unless card.present? && user.present? && (category.present? || subaccount.present?)
        return false
      end
      return false if errors.present?
      # rule exists for same category or subaccount - keep it and move on.
      return true if existing_dupe_rules.present?

      existing_rule_to_archive.map { |r| r.update(deleted_at: Time.current) }

      if rule.save
        card.update(cards_plus: true) unless card.cards_plus?
        true
      else
        rule.errors.map do |error|
          @errors << { error.attribute.to_s => error.detail[:value] }
        end
        false
      end
    end

    def validate
      if !card.companion? && !(card.user_id == user.id)
        @errors << { card_id: 'Only the card owner can set the rules.' }
      end
      if rule_type == 'card_category'

        return if category.accounts.map(&:id).include?(card.account_id)

        @errors << { category_id: 'Category must belong to the card account.' }
      elsif rule_type == 'card_spend_from_goal'
        return if subaccount.account_id == card.account_id && subaccount.active?

        @errors << { subaccount_id: 'Subaccount must belong to the card account and be active.' }
      end
    end
  end
end
