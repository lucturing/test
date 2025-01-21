module AutomationInstances
  module DisbursementStrategies
    class Lunchlady
      attr_reader :instance, :trigger_tx, :disbursements

      delegate :automation, :account, to: :instance, allow_nil: true

      def initialize(automation_instance:, trigger_tx: nil)
        @instance = automation_instance
        @trigger_tx = trigger_tx || automation_instance.tran
        @disbursements = instance.processable_disbursements
        @used_fallback = false
      end

      def disbursement_amounts
        @disbursement_amounts ||=
          begin
            available_amount =
              available_amount_to_disburse
            fallback_amount = fallback_amount_in_cents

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

                  if partial && !@used_fallback && fallback_amount.positive?
                    @used_fallback = true
                    available_amount += fallback_amount
                    amount, partial =
                      recommended_amount(disbursement, available_amount)
                  end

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

      def used_fallback?
        @used_fallback ||= recommended_disbursement_total > available_amount_to_disburse
      end

      def used_fallback_amount
        # do not return negative values
        [recommended_disbursement_total - available_amount_to_disburse, 0].max
      end

      def remaining_amount
        available_amount_to_disburse + (
          used_fallback? ? used_fallback_amount : 0
        ) -
          recommended_disbursement_total
      end

      def recommended_disbursement_total
        @recommended_disbursement_total ||= disbursement_amounts.sum do |da|
          da[:recommended_amount]
        end
      end

      private

      def fallback_amount_in_cents
        @fallback_amount_in_cents ||= if automation&.fallback_to_ats?
                                        [(
                                          account&.balances&.available_checking_balance || 0
                                        ) - available_amount_to_disburse,
                                         0].max
                                      else
                                        0
                                      end
      end

      def available_amount_to_disburse
        @available_amount_to_disburse ||= trigger_tx&.amount_in_cents || account&.last_available_balance || 0
      end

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
