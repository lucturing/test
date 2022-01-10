module Fraud
  class SubmitCardTransactionJob < ActiveJob::Base
    queue_as :low

    def perform(tx_id:)
      tx = Tran.find_by(id: tx_id)
      raise SafeJobRetryError unless tx.present?

      return unless tx.external_trace_id.present?

      processor = Fraud::SubmitCardTransaction.new(tx: tx)

      raise SafeJobRetryError unless processor.process if processor.eligible?
    end
  end
end
