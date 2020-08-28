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
        unless conversation.assigned_admin_id == current_admin.id
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [
                error_response(
                  'convo_id',
                  'could not be commented by current admin'
                )
              ]
            )
          )
        end
        comment =
          conversation.comments.create(creator: current_admin, body: body)
        if comment.persisted?
          conversation.users.map do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::Conversations::NewAdminComment::EVENT,
              meta: { id: comment.id, convo_id: conversation.id }
            )
          end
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
