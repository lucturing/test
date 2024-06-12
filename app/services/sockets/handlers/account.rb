module Sockets
  module Handlers
    class Account < Base
      delegate :users, to: :obj

      def process
        users.map do |user|
          if use_new_arch_for(user)
            PusherClient.new.trigger(
              channel: "private-user-events-#{user.id}",
              message: event,
              data: data.merge(id: obj.id, type: obj.class.name)
            )
          else
            PusherClient.new.trigger(
              channel: "private-accountUpdate-#{obj.id}",
              message: 'account update'
            ) # deprecated
            PusherClient.new.trigger(
              channel: "private-fundingOptions-#{user_id}",
              message: 'funding options updated'
            ) # deprecated
          end
        end
      end
    end
  end
end
