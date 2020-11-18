module Mutations
  class RequestAccountClose < BaseMutation
    description 'Mark all unread comments in a conversation as read by the current user'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the conversation to mark as read'

    field :conversation, Types::ConversationType, null: true

    def resolve(id:)
      return nil unless current_user
      convo =
        current_user.conversations.includes(comments: :comment_read_receipts)
          .find_by(id: id)
      return nil unless convo
      convo.comments.map do |comment|
        if !comment.comment_read_receipts.where(user: current_user).exists?
          comment.comment_read_receipts.create(
            user: current_user, read_at: Time.now.utc
          )
        end
      end

      OpenStruct.new(conversation: convo.reload)
    end
  end
end
