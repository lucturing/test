module Users
  class AccountClosureDriveJob < ActiveJob::Base
    queue_as :low

    def perform(ids: nil)
      if ids
        convo =
          Conversation.create(
            chat_enabled: true,
            subject: 'Closing your account',
            helpdesk: true,
            code: Conversation::SUPPORT_CODE
          )
        category = ConversationCategory.find_by(name: 'Close account')
        convo.conversation_categories << category
        convo.save

        ids.map do |id|
          convo.user_conversations.create(user_id: id)
        end

        convo.comments.create(
          creator: Admin.system_account,
          body: "Hi!\nAs previously communicated, your Zeta Account is scheduled for closure no later than May 9, 2025. If you missed our previous communications, more info is available at our website - [https://www.askzeta.com](https://www.askzeta.com).\n\nWe currently see your account is at a $0.00 balance. If we don't hear from you in the next 7 days, we will proceed with closing your account. If you have any questions, please let me know."
        )
        convo.update(status: 'waiting on user')
      else
        Account.open.where.not(
          id: Accounts::SunsetClosureJob::EXCLUDE_IDS
        ).where(
          last_current_balance: 0
        ).map do |account|
          Users::AccountClosureDriveJob.perform_later(ids: account.user_ids)
        end

      end
    end
  end
end
