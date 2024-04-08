module PushNotifications
  class MetaRollup
    attr_accessor :push_rollup, :push_events

    def initialize(push_rollup:)
      @push_rollup = push_rollup
      @push_events = push_rollup.push_events
    end

    def to_h
      h = { 'push_rollup_id' => push_rollup.id }
      ids = []
      push_events
        .map(&:meta)
        .map do |m|
          h.merge!(m)
          ids << OpenStruct.new(m).id
        end
      ids.compact!
      h['ids'] = ids if ids.present?

      h
    end
  end
end
