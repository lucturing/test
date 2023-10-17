module AutomationInstances
  module DisbursementCalculators
    class BillRecommendation
      attr_reader :bill, :automation_instance, :available_amount
      delegate :account,
               :automation,
               :transaction_detection_range,
               to: :automation_instance

      def initialize(bill:, automation_instance:, available_amount:)
        @bill = bill
        @automation_instance = automation_instance
        @available_amount = available_amount
      end

      def amount_in_cents
        balance_amortized =
          if next_due_date.before?(next_automation_date)
            predicted_balance_at_next_due_date
          else
            predicted_balance_at_next_due_date.div(
              automations_before_next_due_date
            )
          end + incoming_transfer_amount + incoming_recurring_transfer_amount

        return 0 if balance_amortized >= obligation_before_next_automation
        (obligation_before_next_automation - balance_amortized).clamp(
          0,
          available_amount
        )
      end

      def incoming_automations
        # Find all automations that target this bill reserve
        @incoming_automations ||=
          account
            .automations
            .not_deleted
            .active
            .where.not(id: automation.id)
            .not_deleted
            .active
            .targeting(bill.bill_reserve)
      end

      def incoming_user_automation_amount
        incoming_automations
          .user_defined
          .filter_map do |automation|
            count =
              automation
                .derived_schedule_dates
                .select { |date| date <= next_due_date }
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

      def incoming_lunchlady_automation_counts
        incoming_automations.lunchlady.filter_map do |automation|
          count =
            automation
              .derived_schedule_dates
              .select { |date| date <= next_due_date }
              .count
          count.positive? && count
        end
      end

      def incoming_transfer_amount
        @incoming_transfer_amount ||=
          Transfer
            .unprocessed
            .where(recurring_transfer_id: nil, to: bill.bill_reserve)
            .where('process_on <= ?', next_due_date)
            .sum(:amount_in_cents)
      end

      def incoming_recurring_transfer_amount
        @incoming_recurring_transfer_amount ||=
          RecurringTransfer
            .not_deleted
            .where(to: bill.bill_reserve)
            .sum do |rt|
              rt
                .schedule_calc
                .list
                .select { |date| date <= next_due_date }
                .count * rt.amount_in_cents
            end
      end

      def predicted_balance_at_next_due_date
        # Start with Bill Reserve’s current balance
        bill.bill_reserve.balance_in_cents + incoming_user_automation_amount
      end

      def obligation_before_next_automation
        @obligation_before_next_automation ||=
          if next_due_date.before?(next_automation_date)
            bill_payments_per_automation =
              bill
                .schedule
                .filter_map do |date|
                  if bill
                       .bill_payments
                       .not_canceled
                       .find_by(due_date: date)
                       &.completed?
                    next
                  end
                  next unless Date.parse(date) <= next_due_date
                end
                .count

            (bill.amount_in_cents * bill_payments_per_automation)
          elsif next_due_date.after?(next_automation_date) ||
                next_due_date == next_automation_date
            (bill.amount_in_cents / automations_before_next_due_date)
          end
      end

      def next_due_date
        @next_due_date ||= bill.next_unpaid_due_date
      end

      def next_automation_date
        @next_automation_date ||=
          automation_instance.automation.schedule_calc.date_after(
            date: automation_instance.process_on
          )
      end

      def automations_before_next_due_date
        @automations_before_next_due_date ||=
          begin
            dates =
              automation.derived_schedule_dates.select do |date|
                date <= next_due_date
              end

            if dates.any? { |date| transaction_detection_range.include?(date) }
              dates.count
            else
              dates.count + 1
            end + incoming_lunchlady_automation_counts.sum
          end
      end
    end
  end
end
