module Activity
  module AutomationPlus
    class AutomationExpired < Activity::Base
      include ApplicationHelper
      EVENT = 'automation_expired'

      def automation
        @automation ||=
          user.automations.find_by(id: meta['automation_id'])
      end

      def team
        @team ||= user.teams.find_by(id: meta['team_id'])
      end

      def process
        return false unless automation&.active?

        last_occurred = if automation.source.is_a?(PaycheckStream)
                          automation.source.last_occurrence_at
                        else
                          automation.trans.maximum(:occurred_at)
                        end
        return false if last_occurred.nil?

        PushNotifications::Creator.new(
          user:,
          title: "⚠️ Update #{automation.name} Automation",
          body: "We've paused your #{automation.name} automation as the last deposit detected was #{
            last_occurred.strftime('%b %-d')
          }. Tap here to update.",
          meta: meta.merge(grouping: 'automationplus', team_id: team&.id),
          event: EVENT,
          priority: 'high',
          no_rollup: true
        ).create
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
