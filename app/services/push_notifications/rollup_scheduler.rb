module PushNotifications
  class RollupScheduler
    attr_accessor :push_rollup

    AVAILABLE_UTC_HOURS = [
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
      23,
      0,
      1,
      2,
      3,
      4,
      5
    ] # 8a ET to 1a ET

    def initialize(push_rollup:)
      @push_rollup = push_rollup
    end

    def enqueue(deliver_at: nil, deliver_now: false)
      if deliver_now || in_delivery_window?
        enqueue_at = deliver_at.present? ? deliver_at : 5.seconds.from_now # little time buffer to allow the db commits to process
      else
        enqueue_at = next_delivery_time
      end

      PushNotifications::RollupDeliveryJob
        .set(wait_until: enqueue_at)
        .perform_later(push_rollup_id: push_rollup.id)
      push_rollup.update(enqueued_at: enqueue_at, status: 'enqueued')
    end

    def in_delivery_window?
      Time.now.utc.hour.in? AVAILABLE_UTC_HOURS
    end

    def next_delivery_time
      return Time.now.utc if in_delivery_window?
      next_available = Time.parse("#{AVAILABLE_UTC_HOURS.first}:00 UTC")
      next_available < Time.now.utc ? next_available + 1.day : next_available
    end
  end
end
