module Activity
  module Users
    class PartnerClaimed < Activity::Base
      EVENT = 'partner_claimed'
      PARTNER_EVENT = 'partner_online'

      def process
        title = "#{user.partner.first_name} is on board!"
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: "Welcome to Zeta. Your account is now open.",
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'overview')
        ).create
        Alert.create(
          user: user.partner,
          title: "Tell #{user.first_name} you're here",
          subtitle: "Tap here to say 👋.",
          event: PARTNER_EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'messages')
        )
        Alert.create(
          user: user,
          title: title,
          subtitle: "Tap here to send #{user.partner.first_name} some ❤",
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