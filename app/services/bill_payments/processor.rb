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
      bill_payment.update(tp_status: 'sent') if bill_payment.autopay?

      if bill_payment.autopay? &&
           bill_payment.context == PaySomeone::Query::BILL_CONTEXT
        add_to_payment_digests
      end
    end

    private

    def add_to_payment_digests
      bill_payment
        .account
        .users
        .each do |u|
          PaymentDigest
            .find_or_create_by(user: u, process_date: bill_payment.send_date)
            .add_to_digest(bill_payment)
        end
    end
  end
end
