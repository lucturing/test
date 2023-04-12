module AccountApplications
  class SubmitterJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      app = AccountApplication.find_by(id: id)
      raise SafeJobRetryError unless app

      app.submit
    end
  end
end
