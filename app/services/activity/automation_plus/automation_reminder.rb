module Activity
  module AutomationPlus
    class AutomationReminder < Activity::Base
      EVENT = 'automation_reminder'

      def automation
        automation_instance&.automation
      end

      def automation_instance
        @automation_instance ||=
          user.automation_instances.find_by(id: meta['automation_instance_id'])
      end

      def process
        return false unless automation&.active?

        deliverable_meta =
          meta.merge(
            grouping: 'automationplus',
            automation_instance_id: automation_instance.id,
            payday_id: automation_instance.id
          ) # remove payday id sometime
        instance_run_date = case automation_instance.process_on
                            when Date.current
                              'today'
                            when Date.current + 1.day
                              'tomorrow'
                            else
                              automation_instance.process_on.strftime('%A, %B %-d')
                            end
        PushNotifications::Creator.new(
          user:,
          title: '💸 Get ready!',
          body: "Your #{automation.name} Automation is scheduled for #{instance_run_date}.",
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
