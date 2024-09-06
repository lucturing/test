module Rules
  class CardCreator
    attr_reader :rule, :errors, :card, :user, :category

    def initialize(card:, user:, category:)
      @user = user
      @card = card
      @category = category
      @errors = []
    end

    def build
      return @rule if @rule

      @rule =
        Rule.new(
          account_ids: [card.account_id],
          name_criteria: usable_name,
          name_match_type: 'card',
          rule_type: 'card_category',
          source: card,
          creator: user
        )
      build_category_effect
      @rule
    end

    def existing_rule_to_archive
      @existing_rule_to_archive ||=
        if rule.rule_type == 'card_category'
          Rule.active.where(source: card, rule_type: rule.rule_type)
        else
          Rule.none
        end
    end

    def create
      return false unless card.present? && user.present? && category.present?

      validate
      return false if errors.present?

      build

      if existing_rule_to_archive.select do |r|
           r.effect['category_id'] == category.id
         end.any?
        return true
      end

      existing_rule_to_archive.map { |r| r.update(deleted_at: Time.current) }
      rule.save

      if rule.save
        # If the card is not already marked as a Cards+ card, mark it now
        card.update(cards_plus: true) unless card.cards_plus?
        return true
      end
      rule.errors.map do |error|
        @errors << { error.attribute.to_s => error.detail[:value] }
      end
      false
    end

    def build_category_effect
      @rule.effect = { category_id: category.id }
    end

    def validate
      if !card.companion? && !(card.user_id == user.id)
        @errors << { card_id: 'Only the card owner can set the rules.' }
      end

      return if category.accounts.map(&:id).include?(card.account_id)

      @errors << { category_id: 'Category must belong to the card account.' }
    end

    def usable_name
      card.physical? ? "Physical card ****#{card.last_four}" : card.name
    end
  end
end
