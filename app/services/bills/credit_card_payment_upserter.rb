module Bills
  class CreditCardPaymentUpserter
    DAY_BUFFER = 3 # for fuzzy matching plaid date w/ our pseudo dates

    attr_reader :bill, :external_account

    delegate :next_payment_due_date, to: :external_account

    def initialize(bill:)
      @bill = bill.reload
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
          next_scheduled_date
        end
    end

    def process
      return false unless external_account && bill&.active? && adjusted_date

      payment ? update : create
      ensure_next_outstanding_payment
      payment
    end

    def create
      if payment
        update
      else
        @payment =
          bill.bill_payments.create(
            account: bill.account,
            amount_in_cents: payment_amount,
            due_date: adjusted_date,
            source_synced_at: source_in_sync? ? Time.current : nil
          ) if source_in_sync? || payment_amount > 0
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
        payment.update(canceled_at: nil, status: BillPayment::PENDING_STATUS)
      end

      payment.update(amount_in_cents: payment_amount)
    end

    def ensure_next_outstanding_payment
      return if bill.reload.next_outstanding_bill_payment.present?

      if source_in_sync? || payment_amount && payment_amount > 0
        bill.bill_payments.create!(
          account: bill.account,
          amount_in_cents: payment_amount,
          due_date: next_estimated_date,
          source_synced_at: source_in_sync? ? Time.current : nil
        )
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

    def payment
      @payment ||=
        BillPayment.find_by(
          bill: bill,
          due_date:
            (adjusted_date - DAY_BUFFER.days)..(adjusted_date + DAY_BUFFER.days)
        )
    end

    def next_scheduled_date
      @next_scheduled_date ||= schedule.next_date
    end

    def next_estimated_date
      schedule.date_after(date: adjusted_date)
    end

    def schedule
      @schedule ||=
        RecurringSchedule.new(
          obj:
            OpenStruct.new(
              day_one: next_payment_due_date.day,
              frequency: 'monthly',
              starts_on: next_payment_due_date
            )
        )
    end
  end
end
