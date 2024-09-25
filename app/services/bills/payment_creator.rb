module Bills
  class PaymentCreator
    attr_reader :bill, :payments, :reissue, :starting_from

    delegate :account, :counterparty, to: :bill

    def initialize(bill:, reissue: false, starting_from: nil)
      @bill = bill
      @reissue = reissue

      # leave the past alone
      @starting_from = [users_current_date, starting_from].compact.max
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
      # after the processing check to make sure theres at least 1 uncancelled future payment.
      if BillPayment
         .where(bill:)
         .where('due_date > ?', starting_from)
         .not_canceled
         .incomplete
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
      @payments
    end

    # used externally
    def schedule_calc
      @schedule_calc ||= RecurringSchedule.new(obj: bill)
    end

    # Only use dates > today as today's payment will have already passed
    def payment_schedule
      @payment_schedule ||=
        schedule_calc
        .list
        .select { |d| bill.autopay? ? d > starting_from : d >= starting_from }
        .sort
    end

    private

    def users_current_date
      # handle the case where the user tries to create a bill for today,
      # but the server time (in UTC) has already rolled over to the next day
      Time
        .current
        .in_time_zone(bill.creator.timezone || User::DEFAULT_TIMEZONE)
        .to_date
    end

    def eligible_dates
      @eligible_dates ||=
        payment_schedule.select do |d|
          if bill.autopay?
            d > starting_from && d <= account.bill_reserve_window_end
          else
            d >= starting_from && d <= account.bill_reserve_window_end
          end
        end
    end

    def backdate_source_trans
      need_to_backdate_source_trans =
        bill.source && bill.source.is_a?(Tran) &&
        bill.source.bill_payment_id.nil?
      return unless need_to_backdate_source_trans

      matched_pmt =
        BillPayment.find_by(
          bill:,
          due_date: bill.source.occurred_at.to_date
        )

      if matched_pmt.present?
        bill.source.update!(bill_payment_id: matched_pmt.id)
        matched_pmt.update!(transaction_appeared_at: bill.source.occurred_at)
      else
        bp =
          BillPayment.create!(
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
          BillPayment.find_by(bill:, due_date: d, canceled_at: nil)
        else
          BillPayment.find_by(bill:, due_date: d)
        end
      return existing if existing.present?

      bp =
        begin
          # due_date is set by the payment on create
          BillPayment.create!(base_bill_params.merge(due_date: d))
        rescue PG::Error, ActiveRecord::RecordNotUnique
          return nil
        end

      bp.persisted? ? bp : nil
    end

    def base_bill_params
      {
        bill:,
        account: bill.account,
        memo: bill.notes,
        amount_in_cents: bill.amount_in_cents,
        payable: bill.autopay?
      }
    end

    def process_payments
      @payments.each do |payment|
        if payment.pending?
          BillPayments::Processor.new(bill_payment: payment).process
        end
      end
    end
  end
end
