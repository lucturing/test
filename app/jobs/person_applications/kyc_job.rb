module PersonApplications
  class KycJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:, retry_job: true)
      pa = PersonApplication.find_by(id: id)
      return unless pa && pa.external_id

      ::Kyc::Sync.new(person_application_id: pa.external_id).process
      return if pa.reload.kyc_datum.present?
      return unless retry_job
      if pa.created_at > 10.minutes.ago
        KycJob
          .set(wait_until: 30.seconds.from_now)
          .perform_later(id: id, retry_job: true)
      end
    end
  end
end
