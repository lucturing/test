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
            validated_disbursements
              .sort_by(&:priority)
              .map do |disbursement|
                amount = recommended_amount(disbursement, available_amount)
                available_amount -= amount
                t = disbursement.target

                if t.is_a?(Goal) && t.completed? && !t.autosave_after_completed
                  {
                    disbursement:,
                    requested_amount: 0,
                    recommended_amount: 0,
                    priority: disbursement.priority,
                    fulfillment_status: AutomationDisbursement::FULFILLED
                  }
                else
                  nsf = amount.zero?
                  partial = amount != 0 && amount < disbursement.amount_in_cents
                  {
                    disbursement:,
                    requested_amount: disbursement.amount_in_cents,
                    recommended_amount: amount,
                    priority: disbursement.priority,
                    fulfillment_status:
                      if nsf
                        AutomationDisbursement::ERROR
                      elsif partial
                        AutomationDisbursement::PARTIALLY_FULFILLED
                      else
                        AutomationDisbursement::FULFILLED
                      end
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

      def validated_disbursements
        @validated_disbursements ||=
          disbursements.filter_map do |d|
            target = d.target
            if target.blank?
              d.update(
                error_message:
                  "Could not find #{d.target_type == 'Account' ? 'an account' : 'a linked account'} to transfer to."
              )
              next
            end

            if d.target_type == 'Account' && target.closed?
              d.update(error_message: 'Can only transfer to open accounts.')
              next
            end

            if d.target_type == 'Counterparty' && target.blacklisted?
              d.update(
                error_message:
                  'This linked account is not currently eligible for transfers.'
              )
              next
            end

            d
          end
      end

      def recommended_amount(disbursement, available_amount)
        disbursement.amount_in_cents.clamp(0, available_amount)
      end
    end
  end
end
