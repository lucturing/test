module Canary
  module Escalations
    class Sre
      def send(message, args = {})
        Raven.capture_message(message, extra: args)
      end
    end
  end
end
