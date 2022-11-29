module Analytics
  module Clients
    class Facebook
      def log_event(event_name:, user:)
        return true # turn this off.
        return false unless fb_pixel_id
        user_data =
          FacebookAds::ServerSide::UserData.new(
            emails: [user.email],
            phones: [user.phone_number],
            client_ip_address: user.last_ip
          )

        event =
          FacebookAds::ServerSide::Event.new(
            event_name: event_name,
            event_time: Time.current.to_i,
            user_data: user_data,
            action_source: 'app'
          )

        request =
          FacebookAds::ServerSide::EventRequest.new(
            pixel_id: fb_pixel_id,
            events: [event]
          )

        request.execute
      end

      def fb_pixel_id
        @fb_offline_event_id ||= ENV.fetch('FB_PIXEL_ID', nil)
      end
    end
  end
end
