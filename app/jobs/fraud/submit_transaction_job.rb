module Fraud
  class SubmitTransactionJob < ActiveJob::Base
    queue_as :low

    def perform(transaction_id:)
      transaction = Tran.find_by(id: transaction_id)
      raise SafeJobRetryError unless transaction.present?

      unless Fraud::SubmitTransaction.new(tran: transaction).process
        raise SafeJobRetryError
      end
    end
  end
end
