module Activity
  module AutomationPlus
    class PaydayReminder < Activity::Base
      EVENT = 'payday_reminder'

      def paycheck
        payday&.paycheck
      end

      def payday
        @payday ||= user.payday_instances.find_by(id: meta['payday_id'])
      end

      def process
        return false unless paycheck&.active?

        deliverable_meta = meta.merge(grouping: 'automationplus')

        PushNotifications::Creator.new(
          user: user,
          title:
            "💸 Your #{paycheck.name} Automation is scheduled for tomorrow.",
          body: 'Need to make a change? Tap to review.',
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta
        ).create
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
