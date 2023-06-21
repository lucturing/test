module AccountApplications
  class LowUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      AccountApplication.find_by(id: id).update_from_source
    end
  end
end
