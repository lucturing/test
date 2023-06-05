module Activity
  module AutomationPlus
    class PaydayDelayed < Activity::Base
      EVENT = 'payday_delayed'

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
        return false unless paycheck&.active? && payday&.pending?

        AutomationPlusMailer.payday_automation_delayed(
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
