module AccountApplications
  class UpdaterJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        app = AccountApplication.find_by(id: id)
        raise SafeJobRetryError unless app

        app.update_from_source
      else
        AccountApplication
          .where(status: 'manual_review', updated_at: 90.days.ago..Time.current)
          .pluck(:id)
          .map { |app_id| UpdaterJob.perform_later(id: app_id) }
      end
    end
  end
end
