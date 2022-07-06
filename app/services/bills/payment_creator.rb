module Bills
  class PaymentCreator
    attr_reader :bill, :payments, :reissue

    delegate :account, :counterparty, to: :bill

    def initialize(bill:, reissue: false)
      @bill = bill
      @reissue = reissue
      @payments = []
    end

    def process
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

      if BillPayment
           .where(bill: bill)
           .where('due_date > ?', Date.current)
           .not_canceled
           .empty?
        i = 0
        while @payments.empty?
          pmt = create_for(payment_schedule[i])
          @payments << pmt if pmt && pmt.persisted?
          i += 1
        end
      end

      backdate_source_trans
      process_payments if bill.autopay?
      update_cached_schedule
      @payments
    end

    # Only use dates > today as today's payment will have already passed
    def payment_schedule
      @payment_schedule ||=
        RecurringSchedule
          .new(obj: bill)
          .list
          .select { |d| d > Date.current }
          .sort
    end

    private

    def eligible_dates
      @eligible_dates ||=
        payment_schedule.select do |d|
          d >= Date.current && d <= account.bill_reserve_window_end
        end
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
            base_bill_params.merge(
              due_date: bill.source.occurred_at,
              transaction_appeared_at: bill.source.occurred_at
            )
          )
        bill.source.update(bill_payment_id: bp.id)
      end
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
          #due_date is set by the payment on create
          BillPayment.create(base_bill_params.merge(due_date: d))
        rescue ActiveRecord::RecordNotUnique
          return nil
        end

      bp.persisted? ? bp : nil
    end

    def base_bill_params
      {
        bill: bill,
        account: bill.account,
        memo: bill.notes,
        amount_in_cents: bill.amount_in_cents,
        payable: bill.autopay?
      }
    end

    def process_payments
      @payments.each do |payment|
        BillPayments::Processor.new(bill_payment: payment).process
      end
    end

    def update_cached_schedule
      bill.update!(cached_schedule: payment_schedule)
    end
  end
end
