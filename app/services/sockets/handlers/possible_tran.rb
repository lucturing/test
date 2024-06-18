module Sockets
  module Handlers
    class PossibleTran < Base
      delegate :account, to: :obj

      def process
        account.users.map do |user|
          if use_new_arch_for(user)
            PusherClient.new.trigger(
              channel: "private-user-events-#{user.id}",
              message: event,
              data:
                data.merge(
                  account_id: account.id,
                  id: obj.id,
                  type: obj.class.name
                )
            )
          else
            PusherClient.new.trigger(
              channel: "private-comingUp-#{user.id}",
              message: 'possible tran modified'
            ) # deprecated
          end
        end
      end
    end
  end
end
