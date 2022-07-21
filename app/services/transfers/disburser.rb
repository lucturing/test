module Transfers
  class Disburser
    include ::TransferrableLookup

    attr_reader :tx, :transfer

    delegate :transfer, to: :tx

    def initialize(tx:)
      @tx = tx.reload
    end

    def mark_timestamps
      return if transfer.transaction_appeared_at?
      transfer.update(transaction_appeared_at: tx.created_at)
      if transfer.source.is_a?(BillPayment) && transfer.source.trans.blank?
        tx.update(bill_payment: transfer.source)
        transfer.source.update(
          transaction_appeared_at: tx.created_at,
          status: BillPayment::COMPLETED_STATUS
        )
      end
    end

    def processor
      transfer.external_book? ? Disbursers::ExternalBook : Disbursers::General
    end

    def process
      return false unless transfer && transfer.persisted?

      mark_timestamps
      transfer.update_completion_estimate

      processor.new(tx: tx).process
    end
  end
end
