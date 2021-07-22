module Transactions
  class GoalAdjuster
    attr_reader :tx, :goal, :errors

    delegate :amount_in_cents, :account, to: :tx

    def initialize(tx:, goal:)
      @tx = tx
      @goal = goal.reload # to make sure we have fresh balance data
      @errors = []
    end

    def valid?
      tx.account_id == goal.account_id
    end

    def apply(allow_credit: false)
      unless valid?
        @errors << { goal: 'Does not have access to that account' }
        return false
      end

      if tx.goal_id
        @errors << { tx: 'already belongs to a goal' }
        return false
      end

      if !allow_credit && tx.credit?
        @errors << {
          tx:
            "Credit transactions can't be applied to goals. Please transfer funds instead"
        }
        return false
      end

      if tx.amount_in_cents.abs > goal.balance_in_cents
        @errors << {
          tx: 'Cannot be associated - transaction amount exceeds goal balance'
        }
        return false
      end

      # reload the goal just to make super sure about the balance
      ending_amount = goal.reload.balance_in_cents - amount_in_cents.abs

      if ending_amount < 0
        @errors << {
          tx:
            'Cannot be associated - goal balance would be in the negative after applying'
        }
        return false
      end

      goal.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: 0,
        debit_amount_in_cents: amount_in_cents.abs,
        ending_balance_in_cents: goal.balance_in_cents - amount_in_cents.abs
      )

      tx.update(goal_id: goal.id)
    end

    def revert(allow_credit: false)
      unless tx.goal_id
        @errors << { tx: 'doesnt have a goal to unassociate' }
        return false
      end

      if tx.credit?
        if allow_credit
          remainder = goal.balance_in_cents - amount_in_cents.abs
          goal.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: 0,
            debit_amount_in_cents: amount_in_cents.abs,
            ending_balance_in_cents: remainder < 0 ? 0 : remainder
          )
        else
          @errors << {
            tx:
              "Credit transactions can't be applied to goals. Please transfer funds instead"
          }
          return false
        end
      end
      goal.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: amount_in_cents.abs,
        debit_amount_in_cents: 0,
        ending_balance_in_cents: goal.balance_in_cents + amount_in_cents.abs
      )

      tx.update(goal_id: nil)
    end
  end
end
