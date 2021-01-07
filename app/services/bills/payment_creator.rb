module Bills
  class PaymentCreator
    attr_reader :bill, :payments

    delegate :account, :bill_counterparty, to: :bill

    def initialize(bill:)
      @bill = bill
      @payments = []
    end

    def process
      eligible_dates =
        payment_schedule.select do |d|
          d >= Date.today && d <= bill_reserve_window_end
        end

      if eligible_dates.present?
        eligible_dates.map do |d|
          pmt = create_for(d)
          @payments << pmt if pmt
        end
      else
        pmt = create_for(payment_schedule.first)
        @payments << pmt if pmt
      end
    end

    def payment_schedule
      @payment_schedule ||= Schedule.new(bill: bill).list
    end

    def bill_reserve_window_end
      Date.today + account.bill_reserve_window_days.days
    end

    def create_for(d)
      if BillPayment.exists?(bill: bill, due_date: d, canceled_at: nil)
        return nil
      end

      bp =
        BillPayment.create(
          creator: bill.creator,
          account: bill.account,
          bill_counterparty: bill_counterparty,
          amount_in_cents: bill.amount_in_cents,
          due_date: d,
          bill: bill
        ) #send_date is set by the payment on create

      return nil unless bp.persisted?

      begin
        if bill_counterparty&.tp_id.present?
          BillPayments::Registerer.new(payment: bp).process(
            retry_date_errors: true
          )
        end
      rescue BillPaymentRegistrationError => e
        bp.destroy
      end

      bp
    end
  end
end
