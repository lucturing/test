module Canary
  module Monitors
    module AutomationRules
      class NextInstanceChecker
        attr_reader :obj

        def initialize(obj:)
          @obj = obj
        end

        def process
          return true if obj.deleted? || !obj.automation.active? || next_exists?

          obj.create_automation_instances
          obj.reload
          unless next_exists?
            Escalations::Sre.notify(
              'Automation Rule is not generating next instance',
              { automation_rule_id: obj.id }
            )
            ErrorLog.create(
              location: self.class,
              message: 'Automation Rule is not generating next instance',
              no_notify: true,
              source: obj
            )
          end
        end

        def next_exists?
          return true if obj.deleted? || !obj.automation.active?
          AutomationInstance
            .not_canceled
            .where(automation_rule: obj)
            .where('process_on > ?', Date.current)
            .exists?
        end
      end
    end
  end
end
