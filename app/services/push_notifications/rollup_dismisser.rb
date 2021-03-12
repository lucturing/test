module PushNotifications
  class RollupDismisser
    attr_accessor :rollup, :errors

    def initialize(rollup_id:)
      @rollup = PushRollup.includes(:push_events).find_by(id: rollup_id)
      @errors = []
    end

    def dismiss
      if rollup.blank?
        @errors << 'Push event rollup could not be found.'
        return false
      end

      rollup.push_events.each do |push_event|
        alert_id = push_event.meta.fetch('alert_id', nil)
        next unless alert_id
        Alert.find_by(id: alert_id)&.dismiss!
      end
    end
  end
end
