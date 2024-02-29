module Transfers
  class Disburser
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

      mark_timestamps
      transfer.update_completion_estimate

      return if transfer.status.in?(Transfer::FAILED_STATUSES)

      processor.new(tx: tx).process
    end
  end
end
