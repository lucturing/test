module Kyc
  class ProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      datum = KycDatum.find_by(id: id)
      if datum.blank?
        raise SafeJobRetryError, "KycDatum with id ##{id} not yet found"
      end

      return if datum.processed_at.present?

      if datum.person_application.blank?
        SystemLog.create(
          source: datum,
          context: 'warn',
          event: 'kyc_data_processing_skipped',
          message:
            'No corresponding PersonApplication found for KycDatum; skipping',
          data: {
            kyc_datum_id: id,
            person_application_id: datum.person_application_id,
            object_id: datum.object_id,
            outcome: datum.outcome
          }
        )
        return false
      end

      Kyc::Processor.new(datum).process
    end
  end
end
