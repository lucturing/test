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

      def find_missing_upcoming_payments
        Canary::Monitors::Bills::MissingPaymentChecker.analyze_all
      end

      def ensure_upcoming_payments
        BillPayment
          .where(due_date: 1.day.ago.beginning_of_day..Time.current)
          .where.not(bill_id: nil)
          .map { |bp| bp.bill.create_upcoming_payments }
      end
    end
  end
end
