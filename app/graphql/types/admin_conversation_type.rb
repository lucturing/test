class Types::AdminConversationType < Types::BaseObject
  field :id, ID, null: true
  field :assigned_admin, Types::AdminType, null: true
  field :assigned_admin_id, ID, null: true
  field :chat_enabled, Boolean, null: true
  field :comments, [Types::AdminCommentType], null: true
  field :status, String, null: true
  field :created_at, String, null: true
  def created_at
    @object.created_at.iso8601
  end

  field :helpdesk, Boolean, null: true
  field :helpdesk_status, String, null: true
  field :label, String, null: true
  field :last_comment, Types::AdminCommentType, null: true
  def last_comment
    @object.comments.order(:created_at).last
  end

  field :last_admin_comment, Types::AdminCommentType, null: true
  def last_admin_comment
    @object.comments.where(creator_type: 'Admin').order(created_at: :desc).first
  end

  field :resolved_at, String, null: true
  def resolved_at
    @object.resolved_at&.iso8601
  end
  field :sam_disabled_at, GraphQL::Types::ISO8601DateTime, null: true
  field :source_type, String, null: true
  field :source_id, ID, null: true
  field :subject, String, null: true
  field :sublabel, String, null: true
  field :users, [Types::AdminUserType], null: true
  field :user_ids, [ID], null: true
  field :user_names, String, null: true, method: :user_names
  field :admin_notes, [Types::AdminNoteType], null: true
  field :product_raised, Boolean, null: true
  field :conversation_categories, [Types::ConversationCategoryType], null: true
  field :reminder_date, GraphQL::Types::ISO8601Date, null: true

  field :cx_emails, [Types::AdminCxEmailType], null: true
  field :complaints,
        [Types::AdminCxComplaintType],
        null: true,
        method: :cx_complaints

  field :account_applications,
        [Types::AdminAccountApplicationType],
        null: true
  def account_applications
    return nil unless @object.source_type == 'DocumentationRequest'

    @object.source&.source&.account_applications
  end
end
