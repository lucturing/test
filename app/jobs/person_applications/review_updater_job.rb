module PersonApplications
  class ReviewUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        PersonApplication.find_by(id:).kyc_updater.process
      else
        PersonApplication.valid.where(
          kyc_status: 'manual_review',
          submitted_at: 90.days.ago..Time.current
        ).pluck(:id).map do |pa_id|
          ReviewUpdaterJob.perform_later(id: pa_id)
        end
      end
    end
  end
end
