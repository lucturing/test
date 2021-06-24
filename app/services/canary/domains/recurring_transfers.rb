module Canary
  module Domains
    class RecurringTransfers < Base
      def find_object
        RecurringTransfer.find_by(id: args.id)
      end

      def next_instance_checker
        unless obj
          ErrorLog.create(
            data: args,
            location: self.class,
            message: 'Recurring Transfer could not be found'
          )
          return false
        end
        Monitors::RecurringTransfers::NextInstanceChecker.new(
          recurring_transfer: obj
        ).process
      end
    end
  end
end
