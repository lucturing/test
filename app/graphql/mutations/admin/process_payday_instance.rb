module Mutations
  module Admin
    class ProcessPaydayInstance < BaseMutation
      graphql_name 'AdminProcessPaydayInstance'

      argument :id, ID, required: true
      argument :wire_approval_reason, String, required: false

      field :payday_instance, Types::PaydayInstanceType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin.present?
          return(
            OpenStruct.new(
              payday_instance: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        payday_instance = PaydayInstance.find_by(id: id)

        unless payday_instance.present?
          return(
            OpenStruct.new(
              payday_instance: nil,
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

        unless payday_instance.pending?
          return(
            OpenStruct.new(
              payday_instance: nil,
              errors: [error_response('id', 'Is not in a processable state.')]
            )
          )
        end

        processor =
          PaydayInstances::Processor.new(payday_instance: payday_instance)
        processor.process

        return(
          OpenStruct.new(
            payday_instance: payday_instance.reload,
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
