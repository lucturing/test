module PushNotifications
  class MetaRollup
    attr_accessor :push_rollup, :push_events

    def initialize(push_rollup:)
      @push_rollup = push_rollup
      @push_events = push_rollup.push_events
    end

    def to_h
      h = {}
      ids = []
      push_events.map(&:meta).map do |m|
        h.merge!(m)
        ids << OpenStruct.new(m).id
      end
      h['ids'] = ids.compact

      h
    end
  end
end
