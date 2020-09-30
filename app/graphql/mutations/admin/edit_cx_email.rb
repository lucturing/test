module Mutations
  module Admin
    class EditCxEmail < BaseMutation
      description 'Edit an email record for CX'

      argument :id, ID, required: true
      argument :conversation_id, ID, required: false

      field :cx_email, Types::AdminCxEmailType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, conversation_id: nil)
        unless current_admin
          return(
            OpenStruct.new(
              transaction: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        email = CxEmail.find_by(id: id)
        unless t
          return(
            OpenStruct.new(
              transaction: nil, errors: [error_response('id', 'does not exist')]
            )
          )
        end
        AdminLog.create(
          action: 'Mutations::Admin::EditCxEmail',
          params: { id: id, conversation_id: conversation_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        if conversation_id.present?
          email.update(conversation_id: conversation_id)
        end

        OpenStruct.new(cx_email: email, errors: [])
      end
    end
  end
end
