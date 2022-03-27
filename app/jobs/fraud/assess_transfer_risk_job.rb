module Fraud
  class AssessTransferRiskJob < ActiveJob::Base
    attr_reader :transfer_id, :service
    queue_as :low

    def perform(transfer_id: nil, service: :sameday)
      @transfer_id = transfer_id
      @service = service

      if transfer_id
        raise SafeJobRetryError unless transfer.present?
        handle_single_risk_assessment
      else
        handle_today
      end
    end

    def handle_single_risk_assessment
      processor = Fraud::AssessTransferRisk.new(transfer: transfer)

      if processor.eligible? && processor.external_key
        raise SafeJobRetryError unless processor.process
      elsif processor.eligible?
        AssessTransferRiskJob
          .set(wait_until: 5.minutes.from_now)
          .perform_later(transfer_id: transfer_id)
      end
    end

    def handle_today
      Transfer
        .unprocessed
        .not_canceled
        .ach_debit
        .send(service.to_sym)
        .where('process_on <= ?', Date.current)
        .pluck(:id)
        .each do |id|
          Fraud::AssessTransferRiskJob.perform_later(transfer_id: id)
        end
    end

    def transfer
      @transfer = Transfer.find_by(id: transfer_id)
    end
  end
end
