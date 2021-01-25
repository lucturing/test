module Bills
  class PaymentCreator
    attr_reader :bill, :payments, :reissue

    delegate :account, :bill_counterparty, to: :bill

    def initialize(bill:, reissue: false)
      @bill = bill
      @reissue = reissue
      @payments = []
    end

    def process
      eligible_dates =
        payment_schedule.select do |d|
          d >= Date.today && d <= account.bill_reserve_window_end
        end

      if eligible_dates.present?
        eligible_dates.map do |d|
          pmt = create_for(d)
          @payments << pmt if pmt
        end
      else
        pmt = create_for(payment_schedule.first)

        @payments << pmt if pmt && pmt.persisted?
      end

      # after the fact check to make sure theres atleast 1 uncancelled future payment.

      if BillPayment.where(bill: bill).where('due_date >= ?', Date.today)
           .not_canceled.count == 0
        i = 0
        while @payments.empty?
          pmt = create_for(payment_schedule[i])
          @payments << pmt if pmt && pmt.persisted?
          i += 1
        end
      end

      @payments
    end

    def payment_schedule
      @payment_schedule ||= Schedule.new(bill: bill).list
    end

    def create_for(d)
      existing =
        if reissue
          BillPayment.exists?(bill: bill, due_date: d, canceled_at: nil)
        else
          BillPayment.exists?(bill: bill, due_date: d)
        end
      return nil if existing

      unless BillPayment.new(bill_counterparty: bill_counterparty)
               .derived_send_date(d) > Date.today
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
        Raven.capture_message(e.message, extra: { bill_id: bill.id, date: d })
        bp.destroy
      end

      bp
    end
  end
end
