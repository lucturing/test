module Canary
  module Monitors
    module PaycheckRules
      class NextInstanceChecker
        attr_reader :obj

        def initialize(obj:)
          @obj = obj
        end

        def process
          return true if obj.deleted? || !obj.paycheck.active? || next_exists?

          obj.create_payday_instances
          obj.reload
          unless next_exists?
            Escalations::Sre.notify(
              'Paycheck Rule is not generating next instance',
              { paycheck_rule_id: obj.id }
            )
            ErrorLog.create(
              location: self.class,
              message: 'Paycheck Rule is not generating next instance',
              no_notify: true,
              source: obj
            )
          end
        end

        def next_exists?
          return true if obj.deleted? || !obj.paycheck.active?
          PaydayInstance
            .not_canceled
            .where(paycheck_rule: obj)
            .where('process_on > ?', Date.current)
            .exists?
        end
      end
    end
  end
end
