module Activity
  module Users
    class PartnerClaimed < Activity::Base
      EVENT = 'partner_claimed'

      def process
        PushNotifications::Creator.new(
          user: user,
          title: "#{user.partner.first_name} is on board!",
          body: "Welcome them to Zeta.",
          event: EVENT,
          no_rollup: true
        ).create
      end

      def process_async
        process
      end
    end
  end
end