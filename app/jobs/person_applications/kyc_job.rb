module PersonApplications
  class KycJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:, retry_job: true)
      pa = PersonApplication.find_by(id: id)

      Kyc::Sync.new(person_application_id: pa.external_id).process

      return unless retry_job
      unless pa.reload.kyc_datum.present?
        KycJob
          .set(wait_until: 30.seconds.from_now)
          .perform_later(id: id, no_retry: false)
      end
    end
  end
end
