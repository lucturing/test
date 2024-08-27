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

      bill_payment.send(:preceding_payment_amount) < predicted_balance_at_due_date
    end

    def lunchlady_runs_before_due_date?
      AutomationInstance
        .includes(:automation).upcoming
        .where(
          process_on: Time.current..bill_payment.due_date
        )
        .where(
          automation: Automation.lunchlady.active.not_deleted.targeting(bill_reserve)
        ).exists?
    end

    def predicted_balance_at_due_date
      bill.balance_in_cents + transfer_amount_before_due_date + automation_amount_before_due_date
    end

    def automation_amount_before_due_date
      AutomationInstance.includes(:automation).upcoming.where(
        automation: Automation.user_defined.active.not_deleted.targeting(bill_reserve)
      ).map do |instance|
        disbursement = instance.automation_rule.automation_disbursements.find do |d|
          d.target == bill_reserve
        end
        disbursement.expected_or_processed_amount_in_cents
      end.sum
    end

    def transfer_amount_before_due_date
      Transfer
        .where(
          to: bill_reserve
        ).or(
          Transfer.where(
            from: bill_reserve
          )
        ).not_completed
        .not_canceled
        .not_errored.sum do |transfer|
        transfer.to == bill_reserve ? transfer.amount_in_cents : -transfer.amount_in_cents
      end
    end
  end
end
