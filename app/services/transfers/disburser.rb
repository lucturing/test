module Transfers
  class Disburser
    CHARGE_CHECK_FEES = ENV.fetch('CHARGE_CHECK_FEES', 'false').to_s == 'true'
    include ::TransferrableLookup

    attr_reader :tx, :transfer

    delegate :transfer, to: :tx

    def initialize(tx:)
      @tx = tx.reload
    end

    def mark_timestamps
      unless transfer.transaction_appeared_at?
        transfer.update(transaction_appeared_at: tx.created_at)
      end

      if transfer.source.is_a?(BillPayment) && transfer.source.trans.blank?
        bp = transfer.source
        tx.update(bill_payment: bp) unless tx.bill_payment
        unless bp.transaction_appeared_at
          bp.update(
            transaction_appeared_at: tx.created_at,
            status: BillPayment::COMPLETED_STATUS
          )
        end
      end
    end

    def processor
      transfer.external_book? ? Disbursers::ExternalBook : Disbursers::General
    end

    def process
      return false unless transfer && transfer.persisted?

      charge_fees
      mark_timestamps
      transfer.update_completion_estimate
      processor.new(tx: tx).process
    end

    def charge_fees
      return unless CHARGE_CHECK_FEES
      return unless transfer.fee_eligible?

      # charge check issue fee if transfer is a check
      if transfer.check?
        charger =
          InternalAdjustments::ChargeCreator.new(
            source: transfer,
            creator: Admin.system_account
          )
        adjustment = charger.process
        if charger.errors.present?
          ErrorLog.create(
            location: "#{self.class.name}#charge_fee",
            message: 'Check failed to charge fee',
            data: charger.errors,
            source: transfer
          )
        else
          adjustment.process
        end
      end
    end
  end
end
