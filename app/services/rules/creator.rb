module Rules
  class Creator
    attr_reader :rule, :errors, :tx, :rule_type, :user

    def initialize(tx:, rule_type:, user:)
      @tx = tx
      @rule_type = rule_type
      @user = user
      @errors = []
      build
    end

    def build
      return @rule if @rule
      @rule =
        Rule.new(
          account_ids: [tx.account_id],
          name_criteria: tx.name.downcase.gsub('*', ''),
          name_match_type: 'regexp',
          rule_type: rule_type,
          source: tx,
          creator: user
        )
      build_effect
      @rule
    end

    def existing_rule_to_archive
      @existing_rule_to_archive ||=
        if rule_type == 'category'
          Rule
            .active
            .for_account(tx.account)
            .find_by(name_criteria: tx.name.downcase, rule_type: rule_type)
        elsif rule_type.in?(
              %w[spend_from_bill spend_from_goal spend_from_bill_reserve]
            )
          Rule
            .active
            .for_account(tx.account)
            .find_by(
              name_criteria: tx.name.downcase,
              rule_type: %w[
                spend_from_bill
                spend_from_goal
                spend_from_bill_reserve
              ]
            )
        end
    end

    def create
      return nil if errors.present?
      ActiveRecord::Base.transaction do
        if existing_rule_to_archive
          existing_rule_to_archive.update(deleted_at: Time.current)
        end
        rule.save
      end
      if rule.persisted?
        rule
      else
        rule.errors.map do |error|
          @errors << { error.attribute.to_s => error.detail[:value] }
        end

        nil
      end
    end

    def build_effect
      if rule_type == 'category'
        build_category_effect
      elsif rule_type == 'spend_from_bill'
        build_bill_effect
      elsif rule_type == 'spend_from_goal'
        build_goal_effect
      elsif rule_type == 'spend_from_bill_reserve'
        build_subaccount_effect
      end
    end

    def build_category_effect
      if tx.category_id
        @rule.effect = { category_id: tx.category_id }
      else
        @errors << { category_id: 'Must be a valid category' }
      end
    end

    def build_bill_effect
      if tx.bill_payment && tx.bill_payment.bill_id
        @rule.effect = { bill_id: tx.bill_payment.bill_id }
      else
        @errors << {
          bill_payment_id: 'Must belong to a bill payment from a bill'
        }
      end
    end

    def build_goal_effect
      goal = user.goals.find_by(id: tx.goal_id)

      if goal&.active?
        @rule.effect = { goal_id: tx.goal_id }
      elsif tx.goal && goal.blank?
        @errors << { goal_id: 'Must be one of your goals' }
      else
        @errors << { goal_id: 'Must be an active goal' }
      end
    end

    def build_subaccount_effect
      subaccount = user.subaccounts.find_by(id: tx.subaccount_id)

      if subaccount&.active?
        @rule.effect = { subaccount_id: tx.subaccount_id }
      elsif tx.subaccount && subaccount.blank?
        @errors << { subaccount_id: 'Must be one of your subaccounts' }
      else
        @errors << { subaccount_id: 'Must be an active subaccount' }
      end
    end
  end
end
