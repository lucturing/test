module Transactions
  class EnricherJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      tx = Tran.find_by(id: id)
      return unless tx

      owner_id =
        if tx.transfer.present?
          tx.transfer.creator_id
        elsif tx.external_trace_id.present?
          CardEvent.find_by(trace_id: tx.external_trace_id)&.user&.id
        elsif tx.check_deposit.present?
          tx.check_deposit.creator_id
        elsif tx.bill_payment.present?
          tx.bill_payment.creator_id
        else
          nil
        end
      return unless owner_id
      tx.update(owner_id: owner_id) unless tx.owner_id
      if tx.owner_id
        Enricher.new(transactions: [tx], account: tx.account).process
      end
    end
  end
end
