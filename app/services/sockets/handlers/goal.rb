module Sockets
  module Handlers
    class Goal < Base
      delegate :account, to: :obj

      def process
        account.users.each do |user|
          if use_new_arch_for(user)
            PusherClient.new.trigger(
              channel: "private-user-events-#{user_id}",
              message: event,
              data: {
                id: obj.id,
                type: obj.class.name
              }
            )
          else
            PusherClient.new.trigger(
              channel: "private-user-events-#{user_id}",
              message: 'goal.updated',
              data: {
                id: obj.id,
                type: obj.class.name
              }
            ) # deprecated for name change
            PusherClient.new.trigger(
              channel: "private-accountUpdate-#{account.id}",
              message: 'ledger item saved'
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
