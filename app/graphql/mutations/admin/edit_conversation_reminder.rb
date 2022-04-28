module Mutations
  module Admin
    class EditConversationReminder < BaseMutation
      argument :conversation_id, ID, required: true
      argument :reminder_date, GraphQL::Types::ISO8601Date, required: false

      field :ok, Boolean, null: false
      field :errors, [Types::ErrorType], null: true

      def resolve(conversation_id:, reminder_date: nil)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        conversation = ::Conversation.find_by(id: conversation_id)
        unless conversation
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('conversation', 'does not exist')]
            )
          )
        end

        if reminder_date
          conversation.update(
            reminder_date: reminder_date,
            helpdesk: true,
            code: Conversation::SUPPORT_CODE
          )
        else
          conversation.update(reminder_date: nil)
        end

        AdminLog.create(
          action: 'Mutations::Admin::EditConversationReminder',
          params: {
            conversation_id: conversation_id,
            reminder_date: reminder_date
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
