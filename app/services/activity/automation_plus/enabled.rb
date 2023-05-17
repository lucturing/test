module Activity
  module AutomationPlus
    class Enabled < Activity::Base
      EVENT = 'automation_plus_enabled'

      def team
        @team ||= user.teams.find_by(id: meta['team_id'])
      end

      def process
        return false unless team

        deliverable_meta = meta.merge(grouping: 'zetaplus')
        alert =
          Alert.create(
            user: user,
            title: 'Your free trial starts today. 💪',
            subtitle:
              'Automation+ is now enabled. Your free trial starts today, so tap here to get started.',
            event: EVENT,
            meta: deliverable_meta,
            expires_at: 30.days.from_now,
            team: team
          )

        PushNotifications::Creator.new(
          user: user,
          title: 'Welcome to Automation+ 💪',
          body:
            "Team #{team.name} your free trial starts today! Set up your automations and set your finances on auto pilot.",
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta.merge(alert_id: alert.id)
        ).create
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
