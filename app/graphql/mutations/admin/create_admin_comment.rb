module Mutations
  module Admin
    class CreateAdminComment < BaseMutation
      argument :convo_id, ID, required: true
      argument :body, String, required: true

      field :conversation, Types::AdminConversationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(convo_id:, body:)
        unless current_admin
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        conversation = Conversation.find_by(id: convo_id)

        unless conversation
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('convo_id', 'could not be found')]
            )
          )
        end
        # unless conversation.assigned_admin_id == current_admin.id
        #   return(
        #     OpenStruct.new(
        #       conversation: nil,
        #       errors: [
        #         error_response(
        #           'convo_id',
        #           'could not be commented by current admin'
        #         )
        #       ]
        #     )
        #   )
        # end
        comment =
          conversation.comments.create(creator: current_admin, body: body)

        AdminLog.create(
          action: 'Mutations::Admin::CreateAdminComment',
          params: { id: comment.id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: convo_id
        )
        if comment.persisted?
          OpenStruct.new(conversation: conversation, errors: [])
        else
          OpenStruct.new(
            conversation: conversation, errors: model_errors(comment)
          )
        end
      end
    end
  end
end
