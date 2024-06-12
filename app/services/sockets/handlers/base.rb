module Sockets
  module Handlers
    class Base
      attr_reader :obj, :event, :data

      def initialize(obj:, event:, data: {})
        @obj = obj
        @event = event
        @data = data
      end

      def process
        raise NotImplementedError.new(
                "#process is not implemented for #{obj.class}"
              )
      end

      def use_new_arch_for(u)
        # anything made by a system account should just use new arch
        return true unless u.is_a?(User)
        if u.last_app_version.present?
          Users::AppVersionGate.new(
            required_version:
              Users::AppVersoinGate::MOBILE_USER_EVENTS_REQUIRED_VERSION,
            user_version: u.last_app_version.to_s
          ).access_permitted?
        else
          true
        end
      end
    end
  end
end
