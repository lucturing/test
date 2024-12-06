module AutomationInstances
  module DisbursementStrategies
    class Lunchlady
      attr_reader :instance, :trigger_tx, :disbursements

      def initialize(automation_instance:, trigger_tx: nil)
        @instance = automation_instance
        @trigger_tx = trigger_tx || automation_instance.tran
        @disbursements = instance.processable_disbursements
      end

      def disbursement_amounts
        @disbursement_amounts ||=
          begin
            available_amount =
              trigger_tx&.amount_in_cents ||
              instance.account.last_available_balance
            SmartOrdering
              .new(disbursements:)
              .ordered_disbursements
              .map
              .with_index do |disbursement, i|
                t = disbursement.target
                if t.is_a?(Goal) && t.completed? && !t.autosave_after_completed
                  {
                    disbursement:,
                    requested_amount: 0,
                    recommended_amount: 0,
                    priority: i + 1,
                    fulfillment_status: AutomationDisbursement::FULFILLED
                  }
                else
                  amount, partial =
                    recommended_amount(disbursement, available_amount)
                  available_amount -= amount

                  nsf = amount.zero? && available_amount <= 0

                  {
                    disbursement:,
                    requested_amount: disbursement.amount_in_cents,
                    recommended_amount: amount,
                    fulfillment_status:
                      if nsf
                        AutomationDisbursement::ERROR
                      elsif partial
                        AutomationDisbursement::PARTIALLY_FULFILLED
                      else
                        AutomationDisbursement::FULFILLED
                      end,
                    priority: i + 1
                  }
                end
              end
          end
      end

      def remaining_amount
        trigger_tx.amount_in_cents -
          disbursement_amounts.sum { |da| da[:recommended_amount] }
      end

      private

      def recommended_amount(disbursement, available_amount)
        case disbursement.disbursement_category
        when AutomationDisbursement::BILL
          recommendation =
            AutomationInstances::DisbursementCalculators::BillRecommendation
            .new(
              bill: disbursement.target.bill,
              automation_instance: instance,
              available_amount:
            )
          [recommendation.amount_in_cents, recommendation.partial?]
        when AutomationDisbursement::GOAL, AutomationDisbursement::OTHER_ACCOUNT
          allotted = disbursement.amount_in_cents.clamp(0, available_amount)
          [allotted, allotted < disbursement.amount_in_cents]
        end
      end
    end
  end
end
