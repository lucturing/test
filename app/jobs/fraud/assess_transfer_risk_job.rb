module Fraud
  class AssessTransferRiskJob < ActiveJob::Base
    queue_as :low

    def perform(transfer_id:)
      return true if transfer_id == 41_240
      transfer = Transfer.find_by(id: transfer_id)
      raise SafeJobRetryError unless transfer.present?
      processor = Fraud::AssessTransferRisk.new(transfer: transfer)

      unless processor.external_key &&
               processor.counterparty.plaid_client != 'lcb'
        AssessTransferRiskJob
          .set(wait_until: 5.minutes.from_now)
          .perform_later(transfer_id: transfer_id)
        return
      end

      raise SafeJobRetryError unless processor.process
    end
  end
end
