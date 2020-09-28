module Activity
  module Accounts
    class Approved < Activity::Base
      EVENT = 'account_approved'

      def process
        AnalyticsEvent.create(
          pfm_identity: user.reportable_identity,
          name: 'application-submitted',
          data: { response: 'pass' },
          source: 'ruby',
          target: 'mixpanel'
        )
        AccountApplicationMailer.approved(user).deliver
        convo =
          Conversation.create(
            subject: 'Welcome to Zeta! 👯‍♂️',
            helpdesk: true,
            chat_enabled: true,
            code: Conversation::GENERAL_CODE
          )
        convo.user_conversations.create(user_id: user.id)
        comment =
          Comment.create(
            body:
              "We're excited to be a part of your financial journey! Just as an FYI, you can use messages to chat with your partner or ask Team Zeta for help. Feel free to say 'hi' to us to test it out!",
            creator: Admin.system_account,
            conversation: convo
          )
      end

      def process_async
        process
      end
    end
  end
end
