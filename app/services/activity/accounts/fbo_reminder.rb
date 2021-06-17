module Activity
  module Accounts
    class FboReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'fbo_reminder'

      def process
        return unless user.requires_fbo_opt_in

        title =
          '⚠️ Alert: Opt-in today to get access to our most requested features!'
        body = 'Take two minutes to confirm your info and upgrade your account.'
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: meta.merge(grouping: 'fbo_migration')
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: meta.merge(grouping: 'fbo_migration', alert_id: alert.id)
        ).create
      end

      def process_async
        process
      end
    end
  end
end
