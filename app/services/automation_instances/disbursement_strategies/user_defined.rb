module AutomationInstances
  module DisbursementStrategies
    class UserDefined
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
            disbursements
              .sort_by(&:priority)
              .map do |disbursement|
                amount = recommended_amount(disbursement, available_amount)
                available_amount -= amount
                {
                  disbursement: disbursement,
                  requested_amount: disbursement.amount_in_cents,
                  recommended_amount: amount,
                  priority: disbursement.priority
                }
              end
          end
      end

      def remaining_amount
        trigger_tx.amount_in_cents -
          disbursement_amounts.sum { |da| da[:recommended_amount] }
      end

      private

      def recommended_amount(disbursement, available_amount)
        disbursement.amount_in_cents.clamp(0, available_amount)
      end
    end
  end
end
