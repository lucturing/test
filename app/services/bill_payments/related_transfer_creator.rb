module BillPayments
  class RelatedTransferCreator
    attr_reader :errors, :bill_payment
    delegate :bill, :account, to: :bill_payment

    def initialize(bill_payment:)
      @bill_payment = bill_payment
      @errors = []
    end

    def process
      validate

      if errors.present?
        bill_payment.mark_errored(
          reason:
            errors.first[:error] ||
              'Please contact your concierge or try again.'
        )
        return false
      end

      if errors.blank? && transfer&.persisted?
        bill_payment.reload
        bill_payment.processed!
      else
        bill_payment.mark_errored(
          reason:
            errors.first[:error] ||
              'Please contact your concierge or try again.'
        )
        return false
      end
    end

    def transfer
      @transfer ||=
        begin
          xfer_creator.create
          @errors += xfer_creator.errors
          xfer_creator.transfer
        end
    end

    def creation_params
      @creation_params ||=
        {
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
    end

    private

    def validate
      if bill_payment.reload.transfer.present?
        errors << {
          field: 'transfer',
          error:
            "This bill already has an existing payment for #{bill_payment.due_date.strftime('%B %-d')}."
        }
        return false
      end

      unless bill&.autopay?
        errors << {
          field: 'bill',
          error: 'This bill is not currently set up for auto-pay.'
        }

        return false
      end
    end

    def xfer_creator
      @xfer_creator ||=
        Transfers::Creator.new(user: bill.reload.creator, data: creation_params)
    end
  end
end
