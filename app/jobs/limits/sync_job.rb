module Limits
  class SyncJob < ActiveJob::Base
    queue_as :urgent
    sidekiq_options retry: 10

    def perform(limit_restriction_id:)
      limit_restriction = LimitRestriction.find(limit_restriction_id)

      Limits::Sync.new(limit_restriction: limit_restriction).process
      return true
    rescue Limits::Sync::SyncError => e
      raise SafeJobRetryError, e.message
    end
  end
end
