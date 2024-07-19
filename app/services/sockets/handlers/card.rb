module Sockets
  module Handlers
    class Card < Base
      delegate :user, :account, to: :obj

      def process
        if use_new_arch_for(user)
          PusherClient.new.trigger(
            channel: "private-user-events-#{user.id}",
            message: event,
            data:
              data.merge(
                id: obj.id,
                type: obj.class.name,
                account_id: account.id
              )
          )
        else
          PusherClient.new.trigger(
            channel: "private-accountUpdate-#{account.id}",
            message: 'account update'
          ) # deprecated
        end
      end
    end
  end
end
