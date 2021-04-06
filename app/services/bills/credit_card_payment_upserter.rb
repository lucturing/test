module Bills
  class CreditCardPaymentUpserter
    attr_reader :bill, :external_account, :payment

    delegate :amount_basis,
             :creator,
             :account,
             :bill_counterparty,
             :next_credit_card_payment_amount_in_cents,
             to: :bill
    delegate :balance_in_cents,
             :minimum_payment_amount_in_cents,
             :last_statement_balance_in_cents,
             :next_payment_due_date,
             to: :external_account

    def initialize(bill:)
      @bill = bill
      @external_account = bill.source if bill.source_type == 'ExternalAccount'
    end

    def process
      return false unless external_account
      @payment =
        BillPayment.not_canceled.find_by(
          bill: bill, due_date: next_payment_due_date
        )

      payment ? update : create

      payment
    end

    def create
      if payment
        update
      else
        @payment =
          bill.bill_payments.create(
            creator: creator,
            account: account,
            from: account,
            bill_counterparty: bill_counterparty,
            amount_in_cents: next_credit_card_payment_amount_in_cents,
            due_date: next_payment_due_date,
            will_deliver: true
          )
      end
    end

    def update
      return false unless payment.editable?
      if next_credit_card_payment_amount_in_cents != payment.amount_in_cents
        payment.update_external_account_amount_and_reissue(
          amount_in_cents: next_credit_card_payment_amount_in_cents
        )
      end
    end
  end
end
