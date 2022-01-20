module Bills
  class CreditCardPaymentUpserter
    DAY_BUFFER = 3 # for fuzzy matching plaid date w/ our pseudo dates

    attr_reader :bill, :external_account, :payment

    delegate :next_payment_due_date, to: :external_account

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
        if next_payment_due_date && next_payment_due_date >= Date.current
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
      return false unless external_account && bill&.active? && adjusted_date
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
            creator: bill.creator,
            account: bill.account,
            from: bill.account,
            bill_counterparty: bill.bill_counterparty,
            amount_in_cents: payment_amount,
            due_date: adjusted_date,
            will_deliver: true,
            source_synced_at: source_in_sync? ? Time.current : nil
          ) if source_in_sync? || payment_amount > 0
      end
    end

    def payment_amount
      @payment_amount ||=
        if source_in_sync?
          bill.next_credit_card_payment_amount_in_cents
        else
          if payment&.user_edited_amount
            payment.amount_in_cents
          else
            bill.unsynced_payment_fallback_amount_in_cents
          end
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

      unless payment.canceled_by_user?
        payment.update(canceled_at: nil, tp_status: 'pending')
      end

      # Dont reissue if amount isnt changing
      return true if payment_amount == payment.amount_in_cents

      if payment.enrolled?
        return false unless payment.editable?
        reissue_with_new_amount
      else
        payment.update(amount_in_cents: payment_amount)
      end
    end

    def reissue_with_new_amount
      cancelation = payment.cancel_in_vault

      if cancelation.data&.status == 'canceled'
        payment.update(amount_in_cents: payment_amount)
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
