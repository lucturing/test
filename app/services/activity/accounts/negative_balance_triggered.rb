module Activity
  module Accounts
    class NegativeBalanceTriggered < Activity::Base
      EVENT = 'negative_balance_triggered'

      def account
        user.accounts.find_by(id: meta['id'])
      end

      def process
        return unless account
        account
          .subaccounts
          .select { |g| g.balance_in_cents > 0 }
          .map do |goal|
            goal.ledger_items.create!(
              credit_amount_in_cents: 0,
              debit_amount_in_cents: goal.balance_in_cents.abs,
              ending_balance_in_cents: 0,
              source: activity_event,
              originated_from:
                'Activity::Accounts::NegativeBalanceTriggered#process'
            )
          end
      end

      def process_async
        process
      end
    end
  end
end
