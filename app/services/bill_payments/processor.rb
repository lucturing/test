module BillPayments
  class Processor
    attr_reader :bill_payment

    def initialize(bill_payment:)
      @bill_payment = bill_payment
    end

    def process
      # Right now we dont do much since its submitted to TP way ahead of time
      # We need to ensure the ledger of payment is updated for the parent bill

      bill_payment.bill&.create_upcoming_payments
      bill_payment.update(tp_status: 'sent') unless bill_payment.autopay?

      if bill_payment.autopay? &&
           bill_payment.context == PaySomeone::Query::BILL_CONTEXT
        bill_payment.add_to_payment_digest
      end
    end
  end
end
