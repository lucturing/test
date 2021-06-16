module Canary
  module Escalations
    class Sre
      class << self
        def notify(message, args = {})
          Raven.capture_message(message, extra: args)
        end
      end
    end
  end
end
