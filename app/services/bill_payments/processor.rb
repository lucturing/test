module BillPayments
  class Processor
    class ValidationError < StandardError
    end
    attr_reader :errors, :bill_payment
    delegate :bill, to: :bill_payment

    def initialize(bill_payment:)
      @bill_payment = bill_payment
      @errors = []
    end

    def process
      bill_payment.payable? ? handle_payable : handle_tracked
    rescue ValidationError => e
      log_error(e)
      bill_payment.error!
      false
    ensure
      bill_payment.bill&.create_upcoming_payments
    end

    private

    def handle_tracked
      bill_payment.processed!
    end

    def handle_payable
      validate_bill
      transfer = xfer_creator.create
      if transfer&.persisted?
        bill_payment.processed!
      else
        @errors += xfer_creator.errors
        msg =
          xfer_creator.errors.first&.fetch(
            :error,
            'Please contact your concierge or try again.'
          )
        bill_payment.mark_errored(reason: msg)
      end
    end

    def validate_bill
      unless bill.autopay?
        raise ValidationError,
              "BillPayment #{bill_payment.id} could not be processed (Bill is not autopayable)"
      end
    end

    def xfer_creator
      @xfer_creator ||=
        Transfers::Creator.new(
          user: bill.creator,
          data: {
            amount_in_cents: bill_payment.amount_in_cents,
            from_type: bill.from_type,
            from_id: bill.from_id,
            to_type: 'Counterparty',
            to_id: bill.counterparty_id,
            process_on: bill_payment.due_date,
            source: bill_payment,
            memo: bill.creator.name,
            context: PaySomeone::Query::CONTEXT,
            notes: bill.notes,
            service:
              if bill.counterparty.check?
                Transfer::ON_DEMAND_SERVICE
              else
                Transfer::DEFAULT_SERVICE
              end
          }
        )
    end

    def log_error(e)
      @errors << e.message
      ErrorLog.create(
        data: {
          account_id: bill_payment.account_id,
          bill_payment_id: bill_payment.id,
          user_id: bill&.creator_id,
          bill_id: bill&.id,
          errors: @errors
        },
        location: "#{self.class.name}#process",
        message: e.message,
        source: bill_payment
      )
    end
  end
end
