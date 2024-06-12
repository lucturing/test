module Sockets
  module Handlers
    class Team < Base
      def process
        if event == Deliverer::EVENTS[:team_feature_adoption_level_update]
          obj.members.map do |user|
            if use_new_arch_for(creator)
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
                channel: "private-teamFeatures-#{obj.id}",
                message: 'feature level updated'
              )
            end
          end
        elsif event == Deliverer::EVENTS[:team_update]
          obj.members.map do |user|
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
                channel: "private-fundingOptions-#{user.id}",
                message: 'funding options updated'
              ) # deprecated
            end
          end
        end
      end
    end
  end
end
