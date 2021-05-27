module Trackers
  class ProfileSyncJob < ActiveJob::Base
    queue_as :low

    def perform(profile_id: nil)
      if profile_id
        AnalyticsProfile.find_by(id: profile_id)&.sync
      else
        AnalyticsProfile.where(
          updated_at: 1.hour.ago.beginning_of_hour..Time.current
        ).pluck(:id).map { |sync_id| ProfileSyncJob.perform_later(id: sync_id) }
      end
    end
  end
end
