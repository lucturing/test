module AccountApplications
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      app = AccountApplication.find_by(id: id)
      raise SafeJobRetryError unless app

      app.update_from_source
    end
  end
end
