module Sockets
  module Handlers
    class Bill < Base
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
              channel: "private-accountUpdate-#{account.id}",
              message: 'general bill update'
            ) # deprecated
            PusherClient.new.trigger(
              channel: "private-fundingOptions-#{user.id}",
              message: 'funding options updated'
            ) # deprecated
          end
        end
      end
    end
  end
end
