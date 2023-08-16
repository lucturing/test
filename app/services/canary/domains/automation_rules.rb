module Canary
  module Domains
    class AutomationRules < Base
      def find_object
        AutomationRule.find_by(id: args.id)
      end

      def next_instance_checker
        unless obj
          ErrorLog.create(
            data: args,
            location: self.class,
            message: 'Automation Rule could not be found'
          )
          return false
        end
        Monitors::AutomationRules::NextInstanceChecker.new(obj: obj).process
      end
    end
  end
end
