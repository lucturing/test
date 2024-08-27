module Bills
  class Progress
    attr_reader :bill

    delegate :bill_payments, :account, :bill_reserve, to: :bill
    def initialize(bill)
      @bill = bill
    end

    # We need to update the definitions of “underfunded” bills in order to make
    # sure we’re alerting users at the right time to handle any upcoming bill
    # payments and that we’re not affecting how the lunchlady disburses funds.
    # For a given bill, this bill is underfunded IF it has bill payments that
    # meet the following criteria:
    #   It has a due date in the next {bill reserve window} days
    #   It is “outstanding” - Unpaid AND un-cancelled AND un-skipped AND not expired
    #   Its bill reserve’s projected balance will insufficient to pay it (and
    #     any other obligations) on the due date
    # This will require us to essentially create an in-memory projected ledger
    # - needs thought on how to do performantly. Perhaps pre-calculate BUT WHEN?
    # Consider alternative to in-memory ledger - the logic in the bill payment
    #   model might already handle most of this.

    def underfunded?
      bill_payments.outstanding.in_reserve_window.any? do |payment|
      end
    end

    # def upcoming_payments_in_reserve_window?
    #   .exists?
    # end
    # pr = Bills::Progress.new(Bill.find(34_088))
    # def projected_ledger
    #   bal = 0
    #   [
    #     {
    #       date: Time.current,
    #       amount_in_cents: bill_reserve.balance_in_cents,
    #       direction: 'credit',
    #       source: bill_reserve
    #     },
    #     *[*upcoming_bill_payment_items, *incoming_automations,
    #       *incoming_transfers].sort_by do |item|
    #       item[:date]
    #     end
    #   ].map do |item|
    #     bal += item[:amount_in_cents] * (item[:direction] == 'credit' ? 1 : -1)
    #     {
    #       source_type: item[:source]&.class&.name,
    #       date: item[:date].to_date,
    #       amount_in_cents: item[:amount_in_cents],
    #       direction: item[:direction],
    #       balance_in_cents: bal
    #     }
    #   end
    # end

    # def upcoming_bill_payment_items
    #   bill_payments.outstanding.in_reserve_window.map do |payment|
    #     {
    #       date: payment.due_date,
    #       amount_in_cents: payment.amount_in_cents,
    #       direction: 'debit',
    #       source: payment
    #     }
    #   end
    # end

    # def incoming_automations
    #   AutomationInstance.includes(:automation).upcoming.where(
    #     automation: Automation.active.not_deleted.targeting(bill_reserve)
    #   ).map do |instance|
    #     disbursement = instance.automation_rule.automation_disbursements.find do |d|
    #       d.target == bill_reserve
    #     end
    #     amount_in_cents = disbursement.expected_or_processed_amount_in_cents
    #     {
    #       date: instance.process_on,
    #       amount_in_cents:,
    #       direction: 'credit',
    #       source: instance
    #     }
    #   end
    # end

    # def incoming_transfers
    #   Transfer
    #     .where(
    #       to: bill_reserve
    #     ).or(
    #       Transfer.where(
    #         from: bill_reserve
    #       )
    #     ).not_completed
    #     .not_canceled
    #     .not_errored.map do |transfer|
    #       {
    #         date: transfer.process_on,
    #         amount_in_cents: transfer.amount_in_cents,
    #         direction: transfer.to == bill_reserve ? 'credit' : 'debit',
    #         source: transfer
    #       }
    #     end
    # end
  end
end
