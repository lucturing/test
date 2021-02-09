module BillPayments
  class Processor
    attr_reader :bill_payment

    def initialize(bill_payment:)
      @bill_payment = bill_payment
    end

    def process
      # Right now we dont do much since its submitted to TP way ahead of time
      # We need to ensure the ledger of payment is updated for the parent bill

      if bill_payment.bill
        Bills::PaymentCreator.new(bill: bill_payment.bill).process
      end

      unless bill_payment.bill_counterparty.payment_method.in?(%w[check ach])
        bill_payment.update(tp_status: 'sent')
      end
    end
  end
end
