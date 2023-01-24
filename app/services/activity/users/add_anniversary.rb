module Activity
  module Users
    class AddAnniversary < Activity::Base
      EVENT = 'add_anniversary'

      def process
        title = "When's your & #{partner_name_possessive} special day? 🗓️"
        body = 'Tell us your anniversary date so we can mark our calendar!'
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            expires_at: 15.days.from_now
          )

        if user.push_tokens.present?
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta: meta.merge(grouping: 'overview', alert_id: alert.id)
          ).create
        end
      end

      def process_async
        process
      end

      private

      def partner_name_possessive
        (user.onboarding_partner&.first_name || 'your partner').possessive
      end
    end
  end
end
