module Mutations
  class MarkConversationRead < BaseMutation
    description 'Mark all unread comments in a conversation as read by the current user'

    argument :id, ID, required: true, description: 'The ID of the conversation to mark as read'

    field :conversation, Types::ConversationType, null: true

    def resolve(id:)
      return nil unless current_user
      convo = current_user.conversations.find_by(id: id)
      return nil unless convo
      Comment.where(
        conversation: convo
      ).left_outer_joins(:comment_read_receipts).where(
        comment_read_receipts: {
          id: nil
        }
      ).pluck(:id).map do |id|
        CommentReadReceipt.create(user: current_user, comment_id: id, read_at: Time.now.utc)
      end

      OpenStruct.new(conversation: convo)
    end
  end
end