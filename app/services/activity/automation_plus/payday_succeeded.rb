module Activity
  module AutomationPlus
    class PaydaySucceeded < Activity::Base
      EVENT = 'payday_succeeded'

      def paycheck
        payday&.paycheck
      end

      def payday
        @payday ||= user.payday_instances.find_by(id: meta['payday_id'])
      end

      def team
        @team ||= user.teams.find_by(id: meta['team_id'])
      end

      def process
        return false unless paycheck&.active?

        deliverable_meta = meta.merge(grouping: 'automationplus')

        alert =
          Alert.create(
            user: user,
            source: payday,
            title: "🦾 #{paycheck.name} Automation processed",
            subtitle:
              "You're all set. We processed your #{paycheck.name} automation.",
            event: EVENT,
            meta: deliverable_meta,
            expires_at: 2.weeks.from_now,
            team: team
          )

        PushNotifications::Creator.new(
          user: user,
          title: "🦾 #{paycheck.name} Automation processed",
          body:
            "Your #{paycheck.name} automation ran successfully. Here's to the autopilot life.",
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta.merge(alert_id: alert.id)
        ).create

        AutomationPlusMailer.payday_automation_succeeded(
          user: user,
          payday_instance: payday
        ).deliver
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
