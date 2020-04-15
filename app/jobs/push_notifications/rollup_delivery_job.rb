module PushNotifications
  class RollupDeliveryJob < ActiveJob::Base
    queue_as :urgent

    def perform(push_rollup_id:)
      return if push_rollup_id.nil?
      push_rollup = PushRollup.where(id: push_rollup_id).first

      push_rollup.deliver if push_rollup
    rescue ActiveRecord::ConnectionTimeoutError
      fail
    end
  end
end
