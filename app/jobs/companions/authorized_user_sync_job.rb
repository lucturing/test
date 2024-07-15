module Companions
  class AuthorizedUserSyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(companion_id:)
      companion = Companion.find_by(id: companion_id)

      AuthorizedUserSync.new(companion: companion).process
    end
  end
end
