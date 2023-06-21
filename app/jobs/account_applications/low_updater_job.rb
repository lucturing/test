module AccountApplications
  class LowUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        app = AccountApplication.find_by(id: id)
        raise SafeJobRetryError unless app

        app.update_from_source
      else
        AccountApplication
          .where(status: 'manual_review')
          .pluck(:id)
          .map { |app_id| LowUpdaterJob.perform_later(id: app_id) }
      end
    end
  end
end
