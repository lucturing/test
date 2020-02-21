module PushNotifications
  class BodyRollup
    attr_accessor :push_rollup, :push_events

    def initialize(push_rollup:)
      @push_rollup = push_rollup
      @push_events = push_rollup.push_events
    end

    def to_s
      push_events.one? ? push_events.first.body : multi_body
    end

    def multi_body
      if respond_to?("multi_#{push_rollup.event}".to_sym)
        send("multi_#{push_rollup.event}".to_sym)
      else
        "You have #{push_events.count} new notifications"
      end
    end

    def multi_transaction_update_other_income
      "Tap to view."
    end

    def multi_new_comment
      "You have new unread messages"
    end
  end
end
