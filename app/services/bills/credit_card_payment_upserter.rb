module Bills
  class CreditCardPaymentUpserter
    DAY_BUFFER = 3 # for fuzzy matching plaid date w/ our pseudo dates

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

    def source_in_sync?
      return false unless next_payment_due_date
      next_payment_due_date == adjusted_date
    end

    def adjusted_date
      @adjusted_date ||=
        if next_payment_due_date && next_payment_due_date >= Date.today
          next_payment_due_date
        elsif next_payment_due_date
          RecurringSchedule.new(
            obj:
              OpenStruct.new(
                day_one: next_payment_due_date.day,
                frequency: 'monthly',
                starts_on: next_payment_due_date
              )
          ).next_date
        end
    end

    def process
      unless external_account && bill && bill.active? && adjusted_date
        return false
      end
      @payment =
        BillPayment.find_by(
          bill: bill,
          due_date:
            (adjusted_date - DAY_BUFFER.days)..(adjusted_date + DAY_BUFFER.days)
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
            due_date: adjusted_date,
            will_deliver: true,
            source_synced_at: source_in_sync? ? Time.current : nil
          )
      end
    end

    def update
      return false unless payment.editable?
      if source_in_sync?
        unless payment.source_synced_at
          payment.update(source_synced_at: Time.current)
        end

        # theres a buffer on our guessed days vs real days via plaid.
        payment.update(due_date: adjusted_date)
      end

      # Dont reissue if amount isnt changing
      if next_credit_card_payment_amount_in_cents == payment.amount_in_cents
        return true
      end

      if payment.enrolled?
        return false unless payment.editable?
        reissue_with_new_amount
      else
        update(amount_in_cents: amount_in_cents)
      end
    end

    def reissue_with_new_amount
      cancelation = payment.cancel_in_vault

      if cancelation.data&.status == 'canceled'
        update(amount_in_cents: amount_in_cents)
        if amount_in_cents > 0
          BillPayments::Registerer
            .new(payment: payment)
            .process(retry_date_errors: true)
        end
      else
        return false
      end
    end
  end
end
