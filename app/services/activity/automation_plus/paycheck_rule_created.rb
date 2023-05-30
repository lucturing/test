module Activity
  module AutomationPlus
    class PaycheckRuleCreated < Activity::Base
      EVENT = 'paycheck_rule_created'

      def paycheck_rule
        @paycheck_rule ||= PaycheckRule.find_by(id: meta['paycheck_rule_id'])
      end

      def process
        return false unless paycheck_rule

        title = 'New Paycheck Automation'
        body =
          "#{paycheck_rule.paycheck.creator.first_name} created a new automation. Tap to view."

        deliverable_meta =
          meta.merge(
            grouping: 'automationplus',
            paycheck_id: paycheck_rule.paycheck.id
          )
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: deliverable_meta,
            expires_at: 2.weeks.from_now,
            team: paycheck_rule.paycheck.account.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta.merge(alert_id: alert.id)
        ).create
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
