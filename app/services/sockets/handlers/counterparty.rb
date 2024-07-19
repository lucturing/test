module Sockets
  module Handlers
    class Counterparty < Base
      delegate :creator, to: :obj

      def process
        if use_new_arch_for(creator)
          PusherClient.new.trigger(
            channel: "private-user-events-#{creator.id}",
            message: event,
            data: data.merge(id: obj.id, type: obj.class.name)
          )
        else
          PusherClient.new.trigger(
            channel: "private-fundingOptions-#{creator.id}",
            message: 'funding options updated'
          ) # deprecated
        end
      end
    end
  end
end
