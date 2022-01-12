module Fraud
  class SubmitTransferTransactionJob < ActiveJob::Base
    queue_as :low

    def perform(transaction_id:, chargeback: false)
      transaction = Tran.find_by(id: transaction_id)
      raise SafeJobRetryError unless transaction.present?

      unless Fraud::SubmitTransferTransaction.new(
               tran: transaction,
               chargeback: chargeback
             ).process
        raise SafeJobRetryError
      end
    end
  end
end
