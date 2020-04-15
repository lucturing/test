module Activity
  module Users
    class PartnerClaimed < Activity::Base
      EVENT = 'partner_claimed'

      def process
        title = "#{user.partner.first_name} is on board!"
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: "Welcome them to Zeta.",
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'overview')
        ).create
        Alert.create(
          user: user,
          title: title,
          subtitle: "Tap here to send #{user.partner.first_name} some ❤️",
          event: EVENT,
          expires_at: 5.days.from_now
        )
        UserMailer.partner_claimed(user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end