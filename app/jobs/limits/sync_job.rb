module Limits
  class SyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(limit_restriction_id:)
      limit_restriction = LimitRestriction.find(limit_restriction_id)

      Limits::Sync.new(limit_restriction: limit_restriction).process
    end
  end
end
