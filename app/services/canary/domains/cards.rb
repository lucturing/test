module Canary
  module Domains
    class Cards < Base
      def find_object
        Card.find_by(id: args.id)
      end

      def limit_adjustment_checker
        Monitors::Cards::LimitAdjustmentChecker.new.process
      end

      def limit_sync_checker
        Monitors::Cards::LimitSyncChecker.new(card: obj).process
      end
    end
  end
end
