module PushNotifications
  class TitleRollup
    attr_accessor :push_rollup, :push_events

    def initialize(push_rollup:)
      @push_rollup = push_rollup
      @push_events = push_rollup.push_events
    end

    def to_s
      push_events.one? ? push_events.first.title : multi_title
    end

    def multi_title
      if respond_to?("multi_#{push_rollup.event}".to_sym)
        send("multi_#{push_rollup.event}".to_sym)
      else
        "You have #{push_events.count} new notifications"
      end
    end

    def multi_transaction_update_other_income
      "Money in the bank! You got a bunch of income deposits."
    end

    def multi_new_comment
      "New Messages"
    end
  end
end
