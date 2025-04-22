module Users
  class OutstandingCheckDriveJob < ActiveJob::Base
    queue_as :low

    def perform(ids: nil)
      if ids
        convo =
          Conversation.create(
            chat_enabled: true,
            subject: 'Uncashed check',
            helpdesk: true,
            code: Conversation::SUPPORT_CODE
          )
        category = ConversationCategory.find_by(name: 'Check writing')
        convo.conversation_categories << category
        convo.save

        ids.map do |id|
          convo.user_conversations.create(user_id: id)
        end

        convo.comments.create(
          creator: Admin.system_account,
          body: "Hi!\n\nI wanted to let you know you currently have at least one check sent via Pay Someone that was sent prior to April 1, 2025 that has not been cashed by the recipient. We would recommend reaching out to the recipient to check on their receipt of the check(s) involved. Let us know if you would prefer the check or checks be cancelled and we can work to return those funds to your Zeta Account. We will not be able to resend new checks to those recipients in the event they were lost in the mail or by the recipient. We would recommend sending funds to them in an alternative way using a different account. Please let me know if you have any questions."
        )
        convo.update(status: 'waiting on user')
      else

        Transfer.where(
          provider: 'check_issue',
          status: 'sent'
        ).includes(:account).where(account: { status: 'open' }).where(
          'processed_at < ?', Time.current.beginning_of_month
        ).map do |transfer|
          Users::OutstandingCheckDriveJob.perform_later(
            ids: transfer.creator_type == 'Admin' ? transfer.account.user_ids : [transfer.creator_id]
          )
        end
      end
    end
  end
end
