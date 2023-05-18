module Bills
  class CreditCardPaymentUpserter
    DAY_BUFFER = 3 # for fuzzy matching plaid date w/ our pseudo dates

    attr_reader :bill, :external_account, :payment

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

      payment ? update : create
      ensure_next_outstanding_payment
      payment
    end

    def create
      if payment
        update
      else
        begin
          @payment =
            bill.bill_payments.create(
              account: bill.account,
              amount_in_cents: payment_amount,
              due_date: adjusted_date,
              source_synced_at: source_in_sync? ? Time.current : nil
            ) if source_in_sync? || payment_amount_positive?
        rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
          @payment = nil # make sure its unset so that `payment` can re-find
          update
        end
      end
    end

    def update
      update_payment(payment, new_date: adjusted_date)
    end

    private

    def ensure_next_outstanding_payment
      if bill.next_outstanding_bill_payment.present?
        outstanding_payment = bill.next_outstanding_bill_payment

        # If current payment is next, we just updated it so skip along
        return if outstanding_payment == payment

        # Our assumed date for potential payments
        next_date =
          future_schedule.date_after(
            date: [next_payment_due_date, payment&.due_date].compact.max
          )

        # Just update date & amount to match our future expectations

        update_payment(outstanding_payment, new_date: next_date)
      else
        # Our assumed next date after any existing (potentially completed or skipped) uncancelled payments
        next_date =
          future_schedule.date_after(
            date: [
              next_payment_due_date,
              undeleted_bill_payments.maximum(:due_date)
            ].compact.max
          )

        # Create the next date we believe will appear
        if source_in_sync? || payment_amount_positive?
          begin
            bill.bill_payments.create(
              account: bill.account,
              amount_in_cents: payment_amount,
              due_date: next_date,
              source_synced_at: source_in_sync? ? Time.current : nil
            )
          rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
            return
          end
        end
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

    def payment_amount_positive?
      (payment_amount.present? && payment_amount > 0)
    end

    def payment
      @payment ||=
        BillPayment.find_by(
          bill: bill,
          due_date:
            (adjusted_date - DAY_BUFFER.days)..(adjusted_date + DAY_BUFFER.days)
        )
    end

    def fuzzy_find_payment_by(date:)
      BillPayment.find_by(
        bill: bill,
        due_date: (date - DAY_BUFFER.days)..(date + DAY_BUFFER.days)
      )
    end

    def future_schedule
      @future_schedule ||=
        RecurringSchedule.new(
          obj:
            OpenStruct.new(
              day_one: adjusted_date.day,
              frequency: 'monthly',
              starts_on: adjusted_date
            )
        )
    end

    def undeleted_bill_payments
      bill.bill_payments.not_canceled
    end

    def update_payment(bp, new_date:)
      return unless bp&.editable?

      if source_in_sync?
        bp.update(source_synced_at: Time.current) unless bp.source_synced_at

        # theres a buffer on our guessed days vs real days via plaid.
        bp.update(due_date: new_date)
      end

      bp.update(canceled_at: nil, amount_in_cents: payment_amount)
    end
  end
end
