module Mutations
  module Admin
    class ExpireAutomationInstance < BaseMutation
      argument :id, ID, required: true

      field :payday_instance,
            Types::AutomationInstanceType,
            null: true,
            description: 'DEPRECATED'
      field :automation_instance, Types::AutomationInstanceType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin.present?
          return(
            OpenStruct.new(
              payday_instance: nil,
              automation_instance: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        pi = AutomationInstance.find_by(id:)

        unless pi.present?
          return(
            OpenStruct.new(
              payday_instance: nil,
              automation_instance: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        processor = AutomationInstances::Expirer.new(automation_instance: pi)
        processor.process

        OpenStruct.new(
          payday_instance: pi.reload,
          automation_instance: pi.reload,
          errors: []
        )
      end
    end
  end
end
