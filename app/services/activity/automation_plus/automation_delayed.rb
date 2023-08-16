module Activity
  module AutomationPlus
    class AutomationDelayed < Activity::Base
      EVENT = 'automation_delayed'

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
        return false unless automation&.active? && automation_instance&.pending?

        AutomationPlusMailer.automation_instance_delayed(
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
