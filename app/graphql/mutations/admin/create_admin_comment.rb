module Mutations
  module Admin
    class CreateAdminComment < BaseMutation
      argument :convo_id,
               ID,
               required: true,
               description:
                 'The ID of the conversation the new comment belongs to'
      argument :body,
               String,
               required: true,
               description: 'The comment that should be saved'
      argument :link_target,
               String,
               required: false,
               description: 'URL for an optional link appended to this comment'
      argument :asset,
               Types::Input::AssetInputType,
               required: false,
               description: 'An image to attach to this comment'

      field :conversation, Types::AdminConversationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(convo_id:, body:, link_target: nil, asset: nil)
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

        comment =
          conversation.comments.create(
            creator: current_admin,
            body:,
            link_target:,
            asset_key: asset&.key,
            asset_type: asset&.type
          )
        conversation.user_conversations.update_all(deleted_at: nil,
                                                   updated_at: Time.current)

        AdminLog.create(
          action: 'Mutations::Admin::CreateAdminComment',
          params: {
            id: comment.id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: convo_id
        )
        if comment.persisted?
          conversation.update(assigned_admin: current_admin)
          OpenStruct.new(conversation:, errors: [])
        else
          OpenStruct.new(
            conversation:,
            errors: model_errors(comment)
          )
        end
      end
    end
  end
end
