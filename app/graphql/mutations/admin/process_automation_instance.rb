module Mutations
  module Admin
    class ProcessAutomationInstance < BaseMutation
      graphql_name 'AdminProcessAutomationInstance'

      argument :id, ID, required: true
      argument :wire_approval_reason, String, required: false

      field :automation_instance, Types::AutomationInstanceType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin.present?
          return(
            OpenStruct.new(
              automation_instance: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        automation_instance = AutomationInstance.find_by(id: id)

        unless automation_instance.present?
          return(
            OpenStruct.new(
              automation_instance: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        AdminLog.create(
          action: self.class.name,
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        unless automation_instance.pending?
          return(
            OpenStruct.new(
              automation_instance: nil,
              errors: [error_response('id', 'Is not in a processable state.')]
            )
          )
        end

        processor =
          AutomationInstances::Processor.new(
            automation_instance: automation_instance,
            idempotency_key: "#{current_admin.id}-#{SecureRandom.hex}"
          )
        processor.process

        return(
          OpenStruct.new(
            automation_instance: automation_instance.reload,
            errors:
              processor.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end
    end
  end
end
