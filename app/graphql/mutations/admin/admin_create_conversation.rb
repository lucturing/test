module Mutations
  module Admin
    class AdminCreateConversation < BaseMutation
      argument :user_ids, [ID], required: true
      argument :subject, String, required: true
      argument :body, String, required: true

      field :conversation, Types::AdminConversationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(user_ids:, body:, subject:)
        unless current_admin
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        users = [User.find_by(id: user_ids.first)]
        remaining_ids = user_ids.map(&:to_i) - users.map(&:id)

        if remaining_ids.length > 0
          remaining_ids.map do |id|
            if users.first.onboarding_partner.id == id
              users << users.first.onboarding_partner
            end
          end
        end

        conversation =
          Conversation.create(
            chat_enabled: true,
            subject: subject,
            helpdesk: true,
            code: Conversation::SUPPORT_CODE,
            assigned_admin_id: current_admin.id
          )

        unless conversation
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('user_ids', 'could not be created')]
            )
          )
        end

        users.map do |user|
          conversation.user_conversations.create(user_id: user.id)
        end

        comment =
          conversation.comments.create(creator: current_admin, body: body)

        AdminLog.create(
          action: 'Mutations::Admin::AdminCreateConversation',
          params: {
            user_ids: user_ids,
            subject: subject,
            body: body
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: conversation.id
        )

        OpenStruct.new(conversation: conversation, errors: [])
      end
    end
  end
end
