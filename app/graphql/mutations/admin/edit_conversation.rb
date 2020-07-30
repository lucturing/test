module Mutations
  module Admin
    class EditConversation < BaseMutation
      description 'Edit a conversation'

      argument :id, ID, required: true
      argument :assigned_admin_id, ID, required: false
      argument :resolved, Boolean, required: false

      field :conversation, Types::AdminConversationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, assigned_admin_id: nil, resolved: nil)
        unless current_admin
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        conversation = Conversation.find_by(id: id)

        unless conversation
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end
        if assigned_admin_id
          unless ::Admin.exists?(id: assigned_admin_id)
            return(
              OpenStruct.new(
                conversation: nil,
                errors: [
                  error_response('assigned_admin_id', 'could not be found')
                ]
              )
            )
          end

          conversation.assigned_admin_id = assigned_admin_id
          if conversation.helpdesk_status == 'pending'
            conversation.helpdesk_status = 'assigned'
          end
        end

        if resolved != nil
          if resolved && !conversation.resolved_at
            conversation.resolved_at = Time.now.utc
            conversation.resolved_by_id = current_admin.id
          end
        end

        if conversation.save
          OpenStruct.new(conversation: conversation, errors: [])
        else
          OpenStruct.new(
            conversation: conversation, errors: model_errors(conversation)
          )
        end
      end
    end
  end
end
