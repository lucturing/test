module Fraud
  class AssessTransferRiskJob < ActiveJob::Base
    queue_as :low

    def perform(transfer_id:)
      transfer = Transfer.find_by(id: transfer_id)
      raise SafeJobRetryError unless transfer.present?
      processor = Fraud::AssessTransferRisk.new(transfer: transfer)
      return unless processor.eligible?

      if processor.eligible? && processor.external_key
        raise SafeJobRetryError unless processor.process
      elsif processor.eligible?
        AssessTransferRiskJob
          .set(wait_until: 5.minutes.from_now)
          .perform_later(transfer_id: transfer_id)
      end
    end
  end
end
