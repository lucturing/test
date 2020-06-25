module Activity
  module Accounts
    class NegativeBalanceTriggered < Activity::Base
      EVENT = 'negative_balance_triggered'

      def process
        user.goals.select { |g| g.balance_in_cents > 0 }.map do |goal|
          goal.goal_ledger_items.create!(
            credit_amount_in_cents: 0,
            debit_amount_in_cents: goal.balance_in_cents,
            ending_balance_in_cents: 0,
            source: activity_event
          )
        end
      end

      def process_async
        process
      end
    end
  end
end
