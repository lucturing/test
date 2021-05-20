module Activity
  module Users
    class PartnerClaimed < Activity::Base
      EVENT = 'partner_claimed'
      PARTNER_EVENT = 'partner_online'

      def process
        title = "#{user.partner.first_name} is on board!"
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle:
              "Team work makes the dream work. Zeta makes it easy to send #{
                user.partner.first_name
              } a note.",
            event: EVENT,
            expires_at: 5.days.from_now
          )
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: 'Welcome to Zeta. Your account is now open.',
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'overview', alert_id: alert.id)
        ).create
        Alert.create(
          user: user.partner,
          title: "Tell #{user.first_name} you're here",
          subtitle:
            "Team work makes the dream work. Zeta makes it easy to send #{
              user.first_name
            } a note.",
          event: PARTNER_EVENT,
          meta: meta.merge(grouping: 'messages')
        )
        UserMailer.partner_claimed(user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end
