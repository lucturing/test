module Canary
  module Domains
    class Cards < Base
      def limit_adjustment_checker
        Monitors::Cards::LimitAdjustmentChecker.new.process
      end
    end
  end
end
