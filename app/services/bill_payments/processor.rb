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
        ::BillPayments::RelatedTransferCreator.new(bill_payment: bill_payment)
      creator.process
      unless creator.transfer&.persisted?
        @errors += creator.errors
        msg =
          creator.errors.first&.fetch(
            :error,
            'Please contact your concierge or try again.'
          )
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
        Transfers::Creator.new(**bill_payment.autopay_transfer_creation_params)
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
