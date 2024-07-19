module Sockets
  module Handlers
    class Conversation < Base
      delegate :users, to: :obj

      def process
        PusherClient.new.trigger(
          channel: "private-conversation-#{obj.id}",
          message: 'comment created',
          data: {
            conversation_id: obj.id
          }
        )

        users.map do |user|
          PusherClient.new.trigger(
            channel: "private-conversations-#{user.id}",
            message: 'comment created',
            data: {
              conversation_id: obj.id
            }
          ) # needs done all the time
        end
      end
    end
  end
end
