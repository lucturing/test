module Rules
  class Applier
    attr_reader :tx, :rule

    delegate :effect, to: :rule

    def initialize(tx:, rule:)
      @tx = tx
      @rule = rule
    end

    def process
      case rule.rule_type
      when 'category'
        apply_category
      when 'spend_from_bill'
        apply_spend_from
      when 'spend_from_goal'
        apply_spend_from
      else
        nil
      end
      tx.update(
        applied_rule_ids:
          (tx.applied_rule_ids.map(&:to_i) + [rule.id]).uniq.compact
      )
      tx
    end

    def apply_category
      effect.map do |e|
        attribute = e.keys[0]
        value = e.values[0]

        tx.update(category_id: value) if attribute == 'category_id'
      end
    end

    def apply_spend_from
      effect.map do |e|
        attribute = e.keys[0]
        value = e.values[0]

        if attribute == 'bill_id'
          apply_to_bill(bill_id: value)
        elsif attribute == 'goal_id'
          apply_to_goal(goal_id: value)
        end
      end
    end

    def apply_to_bill(bill_id:)
      return false if tx.bill_payment_id

      bill = Bill.where(creator_id: tx.account.user_ids).find_by(id: bill_id)
      return unless bill & bill.active?
      return if bill.bill_counterparty.payable?

      bp = bill.upcoming_or_uncashed_bill_payments.order(:due_date).first
      return unless bp && bp.trans.empty?

      ActiveRecord::Base.transaction do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: tx.created_at)
      end
    end

    def apply_to_goal(goal_id:)
      return false if tx.goal_id
      goal = Goal.where(creator_id: tx.account.user_ids).find_by(id: goal_id)
      return unless goal && goal.active?
      adj = Transactions::GoalAdjuster.new(tx: tx, goal: goal)
      adj.apply
    end
  end
end
