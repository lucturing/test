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

      # after the processing check to make sure theres atleast 1 uncancelled future payment.

      if BillPayment.where(bill: bill).where('send_date > ?', Date.today)
           .not_canceled.count == 0
        i = 0
        while @payments.empty?
          pmt = create_for(payment_schedule[i])
          @payments << pmt if pmt && pmt.persisted?
          i += 1
        end
      end

      backdate_source_trans

      @payments
    end

    def backdate_source_trans
      need_to_backdate_source_trans =
        bill.source && bill.source.is_a?(Tran) &&
          bill.source.bill_payment_id.nil?
      return unless need_to_backdate_source_trans

      first_pmt = BillPayment.where(bill: bill).order(due_date: :desc).first

      if first_pmt.due_date.to_date == bill.source.occurred_at.to_date
        bill.source.update(bill_payment_id: first_pmt.id)
      else
        bp =
          BillPayment.create(
            bill: bill,
            creator: bill.creator,
            account: bill.account,
            bill_counterparty: bill_counterparty,
            amount_in_cents: bill.amount_in_cents,
            due_date: bill.source.occurred_at,
            send_date: bill.source.occurred_at,
            will_deliver: false,
            transaction_appeared_at: bill.source.occurred_at,
            tp_status: 'sent',
            from: bill.account
          )
        bill.source.update(bill_payment_id: bp.id)
      end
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

      bp =
        begin
          BillPayment.create(
            creator: bill.creator,
            account: bill.account,
            bill_counterparty: bill_counterparty,
            amount_in_cents: bill.amount_in_cents,
            due_date: d,
            bill: bill,
            will_deliver: false
          ) #send_date is set by the payment on create
        rescue ActiveRecord::RecordNotUnique
          return nil
        end

      return nil unless bp.persisted?

      begin
        bp.enroll_in_tp
      rescue BillPaymentRegistrationError => e
        Raven.capture_message(e.message, extra: { bill_id: bill.id, date: d })
        bp.destroy
      end

      bp
    end
  end
end
