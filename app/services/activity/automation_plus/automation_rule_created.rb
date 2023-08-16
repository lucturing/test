module Activity
  module AutomationPlus
    class AutomationRuleCreated < Activity::Base
      EVENT = 'automation_rule_created'

      def automation
        @automation ||= Automation.find_by(id: meta['automation_id'])
      end

      def process
        return false unless automation

        title =
          "New #{automation.paycheck? ? 'Paycheck' : 'Deposit'} Automation"
        body =
          "#{automation.creator.first_name} created a new automation. Tap to view."

        deliverable_meta = meta.merge(grouping: 'automationplus')
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: 'automation_plus_index',
            meta: deliverable_meta,
            expires_at: 2.weeks.from_now,
            team: automation.account.team
          )
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
