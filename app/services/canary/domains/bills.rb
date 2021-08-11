module Canary
  module Domains
    class Bills < Base
      def find_object
        Bill.find_by(id: args.id)
      end

      def find_out_of_plaid_sync
        if obj
          Monitors::Bills::PlaidSyncChecker.new(bill: obj).process
        else
          Monitors::Bills::PlaidSyncChecker.analyze_all
        end
      end
    end
  end
end
