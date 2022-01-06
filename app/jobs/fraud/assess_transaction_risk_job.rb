module Fraud
  class AssessTransactionRiskJob < ActiveJob::Base
    queue_as :low

    def perform(tx_id:)
      tx = Tran.find_by(id: tx_id)
      raise SafeJobRetryError unless tx.present?

      processor = Fraud::AssessTransactionRisk.new(tx: tx)

      raise SafeJobRetryError unless processor.process if processor.eligible?
    end
  end
end
