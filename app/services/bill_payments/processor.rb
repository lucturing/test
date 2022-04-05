module BillPayments
  class Processor
    class ValidationError < StandardError
    end
    attr_reader :bill_payment
    delegate :bill, to: :bill_payment

    def initialize(bill_payment:)
      @bill_payment = bill_payment
    end

    def process
      bill_payment.payable? ? handle_payable : handle_tracked
      bill_payment.bill&.create_upcoming_payments
    end

    private

    def handle_tracked
      bill_payment.completed!
    end

    def handle_payable
      validate_bill
      transfer = create_transfer
      transfer.persisted? ? bill_payment.payment_sent! : bill_payment.error!
    end

    def validate_bill
      unless bill.autopay?
        raise ValidationError,
              "BillPayment #{bill_payment.id} could not be processed (Bill is not autopayable)"
      end
    end

    def create_transfer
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
          service:
            if bill.counterparty.check?
              Transfer::ON_DEMAND_SERVICE
            else
              Transfer::DEFAULT_SERVICE
            end
        }
      ).create
    end
  end
end
