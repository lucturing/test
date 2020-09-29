module Mutations
  module Admin
    class CreateCxEmail < BaseMutation
      description 'Edit a transaction'

      argument :to, ID, required: false
      argument :subject, String, required: true
      argument :content, String, required: true
      argument :conversation_id, ID, required: true
      argument :include_chat_history, Boolean, required: false
      argument :include_sender, Boolean, required: false

      field :cx_email, Types::AdminCxEmailType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        to: CxEmail::DEFAULT_TO,
        subject:,
        content:,
        conversation_id:,
        include_chat_history: false,
        include_sender: true
      )
        unless current_admin
          return(
            OpenStruct.new(
              transaction: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        conversation = Conversation.find_by(id: conversation_id)

        unless conversation
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('convo_id', 'could not be found')]
            )
          )
        end
        unless conversation.assigned_admin_id == current_admin.id
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [
                error_response(
                  'convo_id',
                  'could not be emailed about by current admin'
                )
              ]
            )
          )
        end
        sendable_subject = subject + " | Zeta ID #{conversation.id}"
        sendable_content = content

        if include_sender
          sendable_content +=
            "\n\nThanks!\n\n - #{current_admin.full_name} @ Zeta"
        end

        if include_chat_history
          sendable_content +=
            "\n\nChat Log:\n\n #{conversation.stringified_chat_log}"
        end

        sendable_content +=
          "\n\nThis message was automated from Zeta. Please ensure to reply to support@cx.askzeta.com for automated tracking."

        email =
          CxEmail.create(
            to: CxEmail::DEFAULT_TO,
            from: CxEmail::DEFAULT_FROM,
            subject: sendable_subject,
            content: sendable_content,
            conversation_id: conversation.id,
            direction: 'outbound'
          )

        AdminLog.create(
          action: 'Mutations::Admin::CreateCxEmail',
          params: {
            to: to,
            subject: sendable_subject,
            content: sendable_content.truncate(60) + '...',
            conversation_id: conversation_id,
            include_chat_history: include_chat_history,
            include_sender: include_sender
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        OpenStruct.new(cx_email: email, errors: [])
      end
    end
  end
end
