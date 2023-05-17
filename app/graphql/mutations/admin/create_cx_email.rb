module Mutations
  module Admin
    class CreateCxEmail < BaseMutation
      description 'Edit a transaction'

      argument :to, ID, required: false
      argument :subject, String, required: true
      argument :content, String, required: true
      argument :zeta_context, String, required: true
      argument :conversation_id, ID, required: false
      argument :include_chat_history, Boolean, required: false
      argument :include_sender, Boolean, required: false
      argument :root_email_id, ID, required: false
      argument :attachments, [ApolloUploadServer::Upload], required: false

      field :cx_email, Types::AdminCxEmailType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        to: CxEmail::DEFAULT_TO,
        subject:,
        content:,
        zeta_context:,
        conversation_id: nil,
        include_chat_history: false,
        include_sender: true,
        root_email_id: nil,
        attachments: []
      )
        unless current_admin
          return(
            OpenStruct.new(
              cx_email: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        conversation = Conversation.find_by(id: conversation_id)

        if conversation_id && !conversation
          return(
            OpenStruct.new(
              cx_email: nil,
              errors: [error_response('conversation_id', 'could not be found')]
            )
          )
        end

        sendable_content = content

        if include_sender
          sendable_content +=
            "\n\nThanks!\n\n - #{current_admin.full_name} @ Zeta"
        end
        sendable_subject = subject
        sendable_subject += " | Zeta ID ##{conversation.id}" unless subject
          .downcase.include?("zeta id ##{conversation.id}")

        sendable_content +=
          "\n\nThis message was automated from Zeta. | Zeta ID ##{
            conversation.id
          }"

        if include_chat_history
          sendable_content +=
            "\n\nChat Log:\n\n #{conversation.stringified_chat_log}"
        end

        root_email =
          conversation
            .cx_emails
            .where(context: zeta_context)
            .order(:created_at)
            .first

        last_reply_token =
          conversation
            .cx_emails
            .where(context: zeta_context)
            .order(:created_at)
            .last
            &.reply_token

        email =
          CxEmail.create(
            to: to,
            from: CxEmail::DEFAULT_FROM,
            subject: sendable_subject,
            content: sendable_content,
            context: zeta_context,
            conversation_id: conversation&.id,
            sender: current_admin,
            direction: 'outbound',
            root_email_id: root_email_id ? root_email_id : root_email,
            reply_token: last_reply_token
          )

        if email.persisted?
          attachments.map do |attachment|
            SecureFiles::CxUploader.new(
              file: attachment,
              creator: current_admin,
              cx_email: email
            ).process
          end
          email.reload
          email.deliver

          conversation.update(code: Conversation::SUPPORT_CODE, helpdesk: true)

          AdminLog.create(
            action: 'Mutations::Admin::CreateCxEmail',
            params: {
              to: to,
              cx_email_id: email.id
            },
            admin: current_admin,
            ip_address: context.dig(:log_params, :ip_address),
            browser: context.dig(:log_params, :browser),
            conversation_id: context.dig(:log_params, :conversation_id)
          )

          message = "#{current_admin.first_name} sent an email to TP"
          SystemLog.create(
            creator: current_admin,
            context: 'admin_action',
            event: 'admin_create_cx_email',
            message: message,
            source: conversation.users.first.main_account,
            data: {
              conversation_id: conversation_id,
              zeta_context: zeta_context,
              subject: subject
            }
          )

          OpenStruct.new(cx_email: email, errors: [])
        else
          OpenStruct.new(cx_email: nil, errors: model_errors(email))
        end
      end
    end
  end
end
