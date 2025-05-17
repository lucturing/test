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
        false unless automation&.active?

        # deliverable_meta = meta.merge(grouping: 'automationplus')
        # processed_title = "🦾 #{automation.name} automation processed"
        # partially_processed_title =
        #   "🤖 #{automation.name} automation partially processed"
        # partially_processed_body =
        #   "There weren't enough funds to run all transfers in #{automation.name} automation. Tap here to view details."

        # alert =
        #   Alert.create(
        #     user: user,
        #     source: automation_instance,
        #     title:
        #       if automation_instance.partially_processed?
        #         partially_processed_title
        #       else
        #         processed_title
        #       end,
        #     subtitle:
        #       if automation_instance.partially_processed?
        #         partially_processed_body
        #       else
        #         "You're all set. We processed your #{automation.name} automation."
        #       end,
        #     event: EVENT,
        #     meta: deliverable_meta,
        #     expires_at: 2.weeks.from_now,
        #     team: team
        #   )

        # PushNotifications::Creator.new(
        #   user: user,
        #   title:
        #     if automation_instance.partially_processed?
        #       partially_processed_title
        #     else
        #       processed_title
        #     end,
        #   body:
        #     if automation_instance.partially_processed?
        #       partially_processed_body
        #     else
        #       "Your #{automation.name} automation ran successfully. Here's to the autopilot life."
        #     end,
        #   event: EVENT,
        #   no_rollup: true,
        #   priority: 'high',
        #   meta: deliverable_meta.merge(alert_id: alert.id)
        # ).create

        # AutomationPlusMailer.automation_instance_succeeded(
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
