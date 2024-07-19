module Sockets
  module Handlers
    class TaxFiling < Base
      def process
        obj.filing_users.map do |user|
          if use_new_arch_for(user)
            PusherClient.new.trigger(
              channel: "private-user-events-#{user.id}",
              message: event,
              data: {
                id: obj.id,
                type: obj.class.name
              }
            )
          else
            PusherClient.new.trigger(
              channel: "private-tax-filings-#{user.id}",
              message: 'filing updated'
            )
          end
        end
      end
    end
  end
end
