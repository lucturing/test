module Fraud
  class AssessTransferRiskJob < ActiveJob::Base
    queue_as :low

    def perform(transfer_id:)
      transfer = Transfer.find_by(id: transfer_id)
      raise SafeJobRetryError unless transfer.present?

      unless Fraud::AssessTransferRisk.new(transfer: transfer).process
        raise SafeJobRetryError
      end
    end
  end
end
