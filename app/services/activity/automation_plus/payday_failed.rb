module Activity
  module AutomationPlus
    class PaydayFailed < Activity::Base
      include ApplicationHelper
      EVENT = 'payday_failed'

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
            title: '⚠️ Action Required: Update Your Paycheck Automation',
            subtitle:
              "We didn't detect a #{cents_to_dollars_string(paycheck.amount_in_cents)} #{paycheck.name} paycheck, so your automation expired. Tap to edit.",
            event: EVENT,
            meta: deliverable_meta,
            expires_at: 2.weeks.from_now,
            team: team
          )

        AutomationPlusMailer.payday_automation_failed(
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
