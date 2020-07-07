module Trackers
  class Mixpanel
    attr_accessor :event

    def initialize(event)
      @event = event
    end

    def key
      ENV['MIXPANEL_KEY']
    end

    def enable_delivery?
      key.present?
    end

    def process
      return true if !enable_delivery?
      return true if event.processed?

      tracker.track(
        event.reportable_identity.global_id,
        event.name,
        additional_data,
        event.ip_address
      )

      event.update(processed_at: Time.now.utc)
    end

    private

    def additional_data
      data.except('ip', :ip).merge(platform_data)
    end

    def data
      event.data
    end

    def platform_data
      { 'mp_lib' => event.source }
    end

    def tracker
      @tracker ||= ::Mixpanel::Tracker.new(key)
    end
  end
end
