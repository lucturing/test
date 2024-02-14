module AutomationInstances
  module DisbursementCalculators
    class CatchUp
      attr_reader :bill, :account, :exclude_automation_id, :target_date

      def initialize(bill:, target_date:, exclude_automation_id: nil)
        @bill = bill
        @account = bill.account
        @exclude_automation_id = exclude_automation_id
        @target_date = target_date
      end

      def amount_in_cents
        if predicted_balance_at_next_due_date >= outstanding_bill_payment_amount
          return 0
        end

        (outstanding_bill_payment_amount - predicted_balance_at_next_due_date)
          .clamp(0, Float::INFINITY)
      end

      def predicted_balance_at_next_due_date
        @predicted_balance_at_next_due_date ||=
          bill.bill_reserve&.balance_in_cents +
            incoming_user_automation_amount + incoming_transfer_amount +
            incoming_recurring_transfer_amount
      end

      private

      def outstanding_bill_payment_amount
        bill
          .bill_payments
          .outstanding
          .where('due_date <= ?', target_date)
          .where(
            if first_lunchlady_run_date
              ['due_date <= ?', first_lunchlady_run_date]
            else
              []
            end
          )
          .sum(:amount_in_cents)
      end

      def incoming_automations
        # Find all automations that target this bill reserve
        @incoming_automations ||=
          account
            .automations
            .not_deleted
            .active
            .where.not(id: exclude_automation_id)
            .not_deleted
            .active
            .targeting(bill.bill_reserve)
      end

      def incoming_user_automation_amount
        @incoming_user_automation_amount ||=
          incoming_automations
            .user_defined
            .filter_map do |automation|
              count =
                automation
                  .derived_completion_dates
                  .select { |date| date < target_date }
                  .count
              count.positive? &&
                count *
                  automation
                    .automation_rule_disbursements
                    .find_by(target: bill.bill_reserve)
                    .amount_in_cents
            end
            .sum
      end

      def first_lunchlady_run_date
        @first_lunchlady_run_date ||=
          incoming_automations
            .lunchlady
            .map do |automation|
              automation
                .derived_completion_dates
                .select { |date| date < target_date }
                .min
            end
            .compact
            .min
      end

      def lunchlady_runs_before_target_date?
        incoming_automations.lunchlady.detect do |automation|
          automation
            .derived_completion_dates
            .select { |date| date < target_date }
            .count
            .positive?
        end
      end

      def incoming_transfer_amount
        @incoming_transfer_amount ||=
          Transfer
            .unprocessed
            .where(recurring_transfer_id: nil, to: bill.bill_reserve)
            .where('process_on <= ?', target_date)
            .sum(:amount_in_cents)
      end

      def incoming_recurring_transfer_amount
        @incoming_recurring_transfer_amount ||=
          RecurringTransfer
            .not_deleted
            .where(to: bill.bill_reserve)
            .sum do |rt|
              rt.schedule_calc.list.select { |date| date < target_date }.count *
                rt.amount_in_cents
            end
      end
    end
  end
end
