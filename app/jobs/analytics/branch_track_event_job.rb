module Analytics
  class BranchTrackEventJob < ActiveJob::Base
    queue_as :urgent

    def perform(global_id:, event:, ip: nil)
      Analytics::Clients::Branch.track_custom(
        global_id: global_id,
        event: event,
        ip: ip
      )
    end
  end
end
