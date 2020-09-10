module PushNotifications
  class RollupDeliveryJob < ActiveJob::Base
    queue_as :urgent

    def perform(push_rollup_id:)
      return if push_rollup_id.nil?
      push_rollup = PushRollup.where(id: push_rollup_id).first

      if push_rollup
        push_rollup.deliver
        unless push_rollup.delivered_at
          push_rollup.update(delivered_at: Time.now.utc)
        end
      end
    rescue ActiveRecord::ConnectionTimeoutError
      fail
    end
  end
end
