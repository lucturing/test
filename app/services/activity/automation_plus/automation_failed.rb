module Activity
  module AutomationPlus
    class AutomationFailed < Activity::Base
      include ApplicationHelper
      EVENT = 'automation_failed'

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

        deliverable_meta =
          meta.merge(
            grouping: 'automationplus',
            payday_id: automation_instance.id
          ) # remove payday_id sometime

        # alert =
        #   Alert.create(
        #     user: user,
        #     source: automation_instance,
        #     title: '⚠️ Action Required: Update Your Automation',
        #     subtitle:
        #       "We didn't detect a #{cents_to_dollars_string(automation_instance.amount_in_cents)} #{automation.name} #{automation.paycheck? ? 'paycheck' : 'deposit'}, so your automation expired. Tap to edit.",
        #     event: EVENT,
        #     meta: deliverable_meta,
        #     expires_at: 2.weeks.from_now,
        #     team: team
        #   )

        # AutomationPlusMailer.automation_instance_failed(
        #   user: user,
        #   automation_instance: automation_instance
        # ).deliver
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
