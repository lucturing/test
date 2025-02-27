module BillPayments
  class ProgressCalculator
    attr_reader :bill_payment

    delegate :bill, to: :bill_payment
    delegate :bill_reserve, :account, to: :bill

    def initialize(bill_payment)
      @bill_payment = bill_payment
    end

    def catch_up_amount_in_cents
      return 0 unless underfunded?

      [bill_payment.amount_in_cents - allocated_to_previous_payments, 0].max
    end

    def underfunded?
      return false if lunchlady_runs_before_due_date?

      payment_total_by_due_date > predicted_balance_at_due_date
    end

    def payment_total_by_due_date
      bill_payment.amount_in_cents + bill_payment.send(:preceding_payment_amount)
    end

    def allocated_to_previous_payments
      [0,
       predicted_balance_at_due_date - bill_payment.send(:preceding_payment_amount)].max
    end

    def lunchlady_runs_before_due_date?
      AutomationInstance
        .includes(:automation).upcoming
        .where(process_on: Time.current..(bill_payment.due_date - 1.day))
        .where(
          automation: Automation
          .lunchlady
          .active
          .not_deleted
          .targeting(bill_reserve)
        ).exists?
    end

    def predicted_balance_at_due_date
      bill_reserve.balance_in_cents +
        onetime_transfer_amount_before_due_date +
        user_defined_automation_amount_before_due_date +
        recurring_transfer_amount_before_due_date
    end

    def user_defined_automation_amount_before_due_date
      account
        .automations
        .not_deleted
        .active
        .user_defined
        .targeting(bill_reserve).filter_map do |automation|
        count =
          automation
          .derived_completion_dates
          .select { |date| date < bill_payment.due_date }
          .count
        count.positive? && count * automation
                                   .automation_rule_disbursements
                                   .find_by(target: bill.bill_reserve)
                                   .amount_in_cents
      end.sum
    end

    def onetime_transfer_amount_before_due_date
      Transfer
        .where(recurring_transfer_id: nil)
        .where(
          to: bill_reserve
        ).or(
          Transfer.where(
            from: bill_reserve
          )
        ).not_completed
        .not_canceled
        .not_errored
        .where(completion_estimate: Time.current..(bill_payment.due_date - 1.day))
        .sum do |transfer|
        transfer.to == bill_reserve ? transfer.amount_in_cents : -transfer.amount_in_cents
      end
    end

    def recurring_transfer_amount_before_due_date
      RecurringTransfer
        .not_deleted
        .where(to: bill_reserve)
        .sum do |rt|
        rt.schedule_calc.list(limit: bill_payment.due_date - 1.day).count *
          rt.amount_in_cents
      end
    end
  end
end
