module AccountApplications
  class UpdateStatusJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      app = AccountApplication.find_by(id: id)
      retry unless app

      Treasury::Apply.new(account_application: app).update_from_source
    end
  end
end
