module AutomationInstances
  module DisbursementStrategies
    class SmartOrdering
      attr_reader :disbursements

      def initialize(disbursements:)
        @disbursements = disbursements
      end

      def ordered_disbursements
        disbursements.sort_by { |d| priority(d) }
      end

      private

      def priority(disbursement)
        [category_order(disbursement), order_within_category(disbursement)]
      end

      def category_order(disbursement)
        case disbursement.disbursement_category
        when AutomationDisbursement::BILL
          1
        when AutomationDisbursement::GOAL
          2
        when AutomationDisbursement::OTHER_ACCOUNT
          3
        end
      end

      def order_within_category(disbursement)
        case disbursement.target_type
        when BillReserve.name
          disbursement.target.bill.next_unpaid_due_date
        else
          disbursement.priority
        end
      end
    end
  end
end
