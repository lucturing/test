module Sockets
  module Handlers
    class Household < Base
      def process
        PusherClient.new.trigger(
          channel: "private-household-#{obj.id}",
          message: 'card updated'
        )
      end
    end
  end
end
