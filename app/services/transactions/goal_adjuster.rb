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

    def apply(allow_credit: false, bypass_association_check: false)
      RedisMutex.with_lock("GoalAdjuster.apply.#{goal.id}") do
        unless valid?
          @errors << { goal: 'Does not have access to that account' }
          return false
        end

        unless bypass_association_check
          if tx.goal_id
            @errors << { tx: 'already belongs to a goal' }
            return false
          end
        end

        unless allow_credit
          if tx.credit?
            @errors << {
              tx:
                "Credit transactions can't be applied to goals. Please transfer funds instead"
            }
            return false
          end
        end

        if tx.debit?
          if tx.amount_in_cents.abs > goal.balance_in_cents
            @errors << {
              tx:
                'Cannot be associated - transaction amount exceeds goal balance'
            }
            return false
          end

          # reload the goal just to make super sure about the balance
          if (goal.reload.balance_in_cents - amount_in_cents.abs) < 0
            @errors << {
              tx:
                'Cannot be associated - goal balance would be in the negative after applying'
            }
            return false
          end

          apply_debit
        else
          apply_credit
        end

        tx.update(goal_id: goal.id)
      end
    rescue RedisMutex::LockError
      @errors << {
        goal:
          'Unable to process at this time. Please try again in a few minutes'
      }
      return false
    end

    # when reverting, dont trust the amount on the transaction, it mutates
    # cuz of check deposit release schedules. so revert amount originally applied for the tx
    # not what the tx currently says its amount is
    def revert(allow_credit: false)
      RedisMutex.with_lock("GoalAdjuster.revert.#{goal.id}") do
        unless tx.goal_id
          @errors << { tx: 'doesnt have a goal to unassociate' }
          return false
        end

        if tx.credit?
          if allow_credit
            # find the last LI for this tx
            li_to_revert =
              LedgerItem
                .where(subaccount: goal, source: tx)
                .order(:created_at)
                .last

            # if theres no existing LI to revert, dont do anything
            return false unless li_to_revert

            # get the amount we had credited to debit that same amount back out
            amount_to_revert = li_to_revert.credit_amount_in_cents

            remainder = goal.balance_in_cents - amount_to_revert.abs
            goal.ledger_items.create!(
              source: tx,
              credit_amount_in_cents: 0,
              debit_amount_in_cents: amount_to_revert.abs,
              ending_balance_in_cents: remainder < 0 ? 0 : remainder # balance cant go to less than 0
            )
          else
            @errors << {
              tx:
                "Credit transactions can't be applied to goals. Please transfer funds instead"
            }
            return false
          end
        else
          apply_credit
        end

        tx.update(goal_id: nil)
      end
    rescue RedisMutex::LockError
      @errors << {
        goal:
          'Unable to process at this time. Please try again in a few minutes'
      }
      return false
    end

    def apply_credit
      goal.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: amount_in_cents.abs,
        debit_amount_in_cents: 0,
        ending_balance_in_cents: goal.balance_in_cents + amount_in_cents.abs
      )
    end

    def apply_debit
      remainder = goal.balance_in_cents - amount_in_cents.abs
      goal.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: 0,
        debit_amount_in_cents: amount_in_cents.abs,
        ending_balance_in_cents: remainder < 0 ? 0 : remainder
      )
    end
  end
end
