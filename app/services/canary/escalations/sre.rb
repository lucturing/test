module Canary
  module Escalations
    class Sre
      class << self
        def notify(message, args = {})
          Sentry.capture_message(message, extra: args)
        end
      end
    end
  end
end
