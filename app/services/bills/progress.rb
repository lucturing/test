module Bills
  class Progress
    attr_reader :bill

    delegate :bill_payments, :account, :bill_reserve, to: :bill
    def initialize(bill)
      @bill = bill
    end

    def underfunded?
      bill_payments.outstanding.in_reserve_window.any? do |payment|
        return payment.underfunded? if bill.smart?

        BillPayments::ProgressCalculator.new(payment).underfunded?
      end
    end
  end
end
