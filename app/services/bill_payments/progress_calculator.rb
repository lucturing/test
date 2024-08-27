module BillPayments
  class ProgressCalculator
    attr_reader :bill_payment

    delegate :bill, to: :bill_payment
    delegate :bill_reserve, to: :bill

    def initialize(bill_payment)
      @bill_payment = bill_payment
    end

    def underfunded?
      return false if lunchlady_runs_before_due_date?

      payment_total_by_due_date > predicted_balance_at_due_date
    end

    def payment_total_by_due_date
      bill_payment.amount_in_cents + bill_payment.send(:preceding_payment_amount)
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
      AutomationInstance
        .includes(:automation)
        .where(process_on: Time.current..(bill_payment.due_date - 1.day))
        .upcoming.where(
          automation: Automation.user_defined.active.not_deleted.targeting(bill_reserve)
        ).map do |instance|
        disbursement = instance.automation_rule.automation_disbursements.find do |d|
          d.target == bill_reserve
        end
        disbursement.expected_or_processed_amount_in_cents(for_instance: instance)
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
