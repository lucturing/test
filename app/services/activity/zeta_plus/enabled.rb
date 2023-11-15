module Activity
  module ZetaPlus
    class Enabled < Activity::Base
      EVENT = 'zeta_plus_enabled'

      def subscription
        @subscription ||= Subscription.find_by(id: meta['subscription_id'])
      end

      def team
        @team ||= Team.find_by(id: meta['team_id'])
      end

      def process
        return false unless subscription&.active?

        deliverable_meta = meta.merge(grouping: 'zetaplus')
        alert =
          Alert.create(
            user: user,
            title: 'Welcome to Automation+ 🦾',
            subtitle:
              "Team #{team.name}, your free trial starts today! Set up your automation and set your finances on autopilot.",
            event: EVENT,
            meta: deliverable_meta,
            team: team,
            expires_at: 30.days.from_now
          )

        PushNotifications::Creator.new(
          user: user,
          title: 'Your free trial starts today. 🦾',
          body: 'Automation+ is now enabled! Tap here to get started.',
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta.merge(alert_id: alert.id)
        ).create

        ZetaPlusMailer.enabled(user: user, subscription: subscription)
          .deliver_later
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
