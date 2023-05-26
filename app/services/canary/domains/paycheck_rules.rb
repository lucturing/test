module Canary
  module Domains
    class PaycheckRules < Base
      def find_object
        PaycheckRule.find_by(id: args.id)
      end

      def next_instance_checker
        unless obj
          ErrorLog.create(
            data: args,
            location: self.class,
            message: 'Paycheck Rule could not be found'
          )
          return false
        end
        Monitors::PaycheckRules::NextInstanceChecker.new(obj: obj).process
      end
    end
  end
end
