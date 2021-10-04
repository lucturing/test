module Activity
  module Accounts
    class FboReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'fbo_reminder'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        return unless user.requires_fbo_opt_in

        title = '⚠️ Alert: Upgrade your account'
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
          meta:
            meta.merge(
              grouping: 'fbo_migration',
              alert_id: alert.id,
              team_id: account&.team&.id
            )
        ).create
      end

      def process_async
        process
      end
    end
  end
end
