module Activity
  module AutomationPlus
    class AutomationSucceeded < Activity::Base
      EVENT = 'automation_succeeded'

      def automation
        automation_instance&.automation
      end

      def automation_instance
        @automation_instance ||=
          user.automation_instances.find_by(id: meta['automation_instance_id'])
      end

      def team
        @team ||= user.teams.find_by(id: meta['team_id'])
      end

      def process
        return false unless automation&.active?

        deliverable_meta = meta.merge(grouping: 'automationplus')

        alert =
          Alert.create(
            user: user,
            source: automation_instance,
            title: "🦾 #{automation.name} Automation processed",
            subtitle:
              "You're all set. We processed your #{automation.name} automation.",
            event: EVENT,
            meta: deliverable_meta,
            expires_at: 2.weeks.from_now,
            team: team
          )

        PushNotifications::Creator.new(
          user: user,
          title: "🦾 #{automation.name} Automation processed",
          body:
            "Your #{automation.name} automation ran successfully. Here's to the autopilot life.",
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta.merge(alert_id: alert.id)
        ).create

        AutomationPlusMailer.automation_instance_succeeded(
          user: user,
          automation_instance: automation_instance
        ).deliver
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
