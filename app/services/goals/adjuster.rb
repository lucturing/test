module Goals
  class Adjuster
    attr_reader :tx, :goal

    def initialize(tx:)
      @tx = tx
      @goal = Goal.find_by(id: tx.goal_id)
    end

    def can_adjust_goal?
      tx.account.user_ids.map(&:to_s) == goal.user_ids.map(&:to_s) ||
        tx.account.user_ids.map(&:to_s) == goal.user_ids.map(&:to_s).reverse
    end

    def already_adjusted?
      GoalLedgerItem.where(goal: goal, source: tx).exists?
    end

    def direction
      if tx.transfer.from.is_a?(Goal)
        'debit'
      elsif tx.transfer.to.is_a?(Goal)
        'credit'
      end
    end

    def process
      return false unless goal && can_adjust_goal?
      return false if already_adjusted? || !direction
      amt = tx.amount_in_cents.abs
      goal.goal_ledger_items.create(
        skip_funding_trigger: tx.debit?,
        source: tx,
        credit_amount_in_cents: direction == 'credit' ? amt : 0,
        debit_amount_in_cents: direction == 'debit' ? amt : 0,
        ending_balance_in_cents:
          if direction == 'credit'
            goal.balance_in_cents + amt
          else
            goal.balance_in_cents - amt
          end
      )
    end
  end
end
