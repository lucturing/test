class Types::ConversationType < Types::BaseObject
  implements Types::Interface::Model
  field :chat_enabled, Boolean, null: true
  field :source_type, String, null: true
  field :source_id, ID, null: true
  field :subject, String, null: true
  field :users, [Types::UserType], null: true
  def users
    # Makes the account available to the user type as context[:current_account]!
    # https://graphql-ruby.org/queries/executing_queries#scoped-context
    most_relevant_account =
      context[:current_account] || @object.most_relevant_account

    context.scoped_set!(:current_account, most_relevant_account)

    @object.users
  end
  field :helpdesk, Boolean, null: true
  field :is_welcome, Boolean, null: true
  field :user_ids, [ID], null: true
  field :comments, [Types::CommentType], null: true
  def comments
    # Makes the account available to the user type as context[:current_account]!
    # https://graphql-ruby.org/queries/executing_queries#scoped-context
    most_relevant_account =
      context[:current_account] || @object.most_relevant_account

    context.scoped_set!(:current_account, most_relevant_account)

    @object.comments
  end
  field :created_at, String, null: true
  field :team_id, ID, null: true

  def created_at
    @object.created_at.iso8601
  end
  field :last_comment, Types::CommentType, null: true
  def last_comment
    @object.comments.order(:created_at).last
  end
  field :deleted_at, String, null: true
  def deleted_at
    @object
      .user_conversations
      .find_by(user_id: @context[:current_user].id)
      &.deleted_at
      &.iso8601
  end

  field :has_unread, Boolean, null: true
  def has_unread
    return false unless current_user
    other_comments = @object.comments.where.not(creator_id: current_user.id)
    comment_count = other_comments.count
    read_count =
      CommentReadReceipt.where(
        comment: other_comments,
        user_id: current_user.id
      ).count
    comment_count > read_count
  end
end
