module Box
  class ConvoBackfill
    def backfill_convo(folder_id, asset_keys)
      doc_req = DocumentationRequest.find_by(folder_id:)
      return false unless doc_req

      pa = doc_req.source
      return false unless pa

      return true if Conversation.find_by(source: pa).present?

      users = pa.user.is_a?(User) ? [pa.user] : pa.user.host_user

      convo = Conversation.create(
        source: pa,
        subject: Kyc::ManualReview::ConversationCreator::SUBJECT,
        status: 'closed',
        users:,
        code: Conversation::SUPPORT_CODE,
        helpdesk: true,
        conversation_categories: [ConversationCategory.find_by(name: Kyc::ManualReview::ConversationCreator::CATEGORY)],
        created_at: pa.created_at
      )

      convo.reload.user_conversations.update_all(deleted_at: Time.current)

      Comment.create(
        body: 'This conversation was created as part of our filesystem migration. It is used for record-keeping only.',
        creator: Admin.system_account,
        conversation: convo,
        skip_notifications: true,
        skip_subscription_update: true,
        created_at: pa.created_at
      )

      asset_keys.map do |asset_key|
        Comment.create(
          body: '',
          stripped_body: 'uploaded file',
          creator: pa.user,
          conversation: convo,
          skip_notifications: true,
          skip_subscription_update: true,
          asset_key:,
          asset_type: 'image',
          format: 'asset',
          flagged_for_sam: false,
          created_at: pa.created_at
        )
      end
    end
  end
end
