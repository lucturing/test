module Users
  class SpringPersonalDriveJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find_by(id: id)
        convo =
          Conversation.create(
            chat_enabled: true,
            subject: 'Special Access',
            helpdesk: true,
            code: Conversation::PRODUCT_CODE
          )
        category = ConversationCategory.find_by(name: 'Personal Account')
        convo.conversation_categories << category
        convo.save

        convo.user_conversations.create(user_id: user.id)

        comment =
          convo.comments.create(
            creator: Admin.system_account,
            body:
              'Spring is here and Zeta Personal Accounts are in full bloom. For a limited time, you can share this link with anyone to open a Personal Account. No joint account needed. [https://askzeta.com/solo-pass-invite/spring-savings](https://askzeta.com/solo-pass-invite/spring-savings)'
          )
        convo.update(status: 'closed')
      else
        AccountOwnership
          .joins(:account)
          .where(
            account: {
              status: 'open',
              close_requested_at: nil,
              closed_at: nil,
              interest_eligible: true
            }
          )
          .distinct(:user_id)
          .pluck(:user_id)
          .map { |id| Users::SpringPersonalDriveJob.perform_later(id: id) }
      end
    end
  end
end
