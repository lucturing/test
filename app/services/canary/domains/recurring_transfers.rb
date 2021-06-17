module Canary
  module Domains
    class RecurringTransfers < Base
      def find_object
        RecurringTransfer.find_by(id: @args.id)
      end

      def next_instance_checker
        Monitors::RecurringTransfers::NextInstanceChecker.new(
          recurring_transfer: obj
        ).process
      end
    end
  end
end
