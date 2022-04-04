module Fraud
  class SubmitTransferJob < ActiveJob::Base
    sidekiq_options retry: 5
    queue_as :low

    def perform(transfer_id:, chargeback: false, canceled: false)
      transfer = Transfer.find_by(id: transfer_id)
      raise SafeJobRetryError unless transfer.present?

      unless Fraud::SubmitTransferFeedback.new(
               transfer: transfer,
               chargeback: chargeback,
               canceled: canceled
             ).process
        raise SafeJobRetryError
      end
    end
  end
end
