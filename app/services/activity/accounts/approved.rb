module Activity
  module Accounts
    class Approved < Activity::Base
      EVENT = 'account_approved'

      def process
        Alert.create(
          user: user,
          title: 'Welcome to Zeta Joint Cards',
          subtitle: "We can't wait to make your life a whole lot easier.",
          event: 'messages'
        )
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

        msg_one =
          "Hi #{
            user.first_name
          }, so excited to be a part of your financial journey! I’m your dedicated Zeta Concierge and am here for any and all questions you may have."
        msg_one +=
          "\n\nYou can message me if you get stuck or are curious about how something works. I’ll check in with you from time to time to see how things are going and can even do an onboarding session to help you and #{
            user.partner&.first_name || 'your partner'
          } get acquainted with Zeta."
        msg_one += "\n\nFeel free to say hi back. 👋🏾"

        msg_two = 'Book your onboarding session here.'

        comment =
          Comment.create(
            body: msg_one, creator: Admin.system_account, conversation: convo
          )

        comment_two =
          Comment.create(
            body: msg_two,
            creator: Admin.system_account,
            conversation: convo,
            link_target:
              'https://calendly.com/emilyatzeta/zjc-onboarding-session'
          )
      end

      def process_async
        process
      end
    end
  end
end
