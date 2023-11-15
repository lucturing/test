module Resolvers
  module Admin
    class DisbursementPreview < BaseResolver
      graphql_name 'AdminDisbursementPreview'

      argument :automation_instance_id, ID, required: true
      argument :trigger_amount_in_cents, Integer, required: false
      argument :disbursement_strategy, String, required: false

      type Types::AdminDisbursementPreviewType, null: true

      def resolve(
        automation_instance_id:,
        trigger_amount_in_cents: nil,
        disbursement_strategy: nil
      )
        return nil unless current_admin
        automation_instance =
          ::AutomationInstance.find_by(id: automation_instance_id)

        return nil unless automation_instance.present?
        strat =
          disbursement_strategy.presence ||
            automation_instance.automation.disbursement_strategy
        case strat
        when ::Automation::LUNCH_LADY
          calc =
            ::AutomationInstances::DisbursementStrategies::Lunchlady.new(
              automation_instance: automation_instance,
              trigger_tx:
                OpenStruct.new(amount_in_cents: trigger_amount_in_cents)
            )
          OpenStruct.new(
            results: calc.disbursement_amounts,
            remaining_amount: calc.remaining_amount
          )
        when ::Automation::USER_DEFINED
          calc =
            ::AutomationInstances::DisbursementStrategies::UserDefined.new(
              automation_instance: automation_instance,
              trigger_tx:
                OpenStruct.new(amount_in_cents: trigger_amount_in_cents)
            )
          OpenStruct.new(
            results: calc.disbursement_amounts,
            remaining_amount: calc.remaining_amount
          )
        end
      end
    end
  end
end
