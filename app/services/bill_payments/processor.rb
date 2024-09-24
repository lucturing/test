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
      handle_payable if bill_payment.payable?
    rescue ValidationError => e
      log_error(e)
      bill_payment.error!
      false
    ensure
      bill&.create_upcoming_payments
    end

    private

    def handle_payable
      return true if bill_payment.skipped?

      validate_bill

      creator =
        ::BillPayments::RelatedTransferCreator.new(bill_payment:)
      creator.process
      return if creator.transfer&.persisted? && creator.errors.empty?

      @errors += creator.errors

      ErrorLog.create(
        location: "#{self.class.name}#process",
        message: 'Failed to create transfer for autopay bill payment',
        source: bill_payment,
        data: {
          account_id: bill_payment.account_id,
          bill_payment_id: bill_payment.id,
          user_id: bill&.creator_id,
          bill_id: bill&.id,
          errors: @errors
        }
      )
    end

    def validate_bill
      return if bill.autopay?

      raise ValidationError,
            "BillPayment #{bill_payment.id} could not be processed (Bill is not autopayable)"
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
