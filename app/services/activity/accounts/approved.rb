module Activity
  module Accounts
    class Approved < Activity::Base
      EVENT = 'account_approved'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        alert =
          Alert.create(user: user, title: title, subtitle: body, event: EVENT)

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: push_body,
          event: EVENT,
          no_rollup: true,
          meta:
            meta.merge(
              grouping: 'messages',
              alert_id: alert.id,
              team_id: account&.team&.id
            ),
          priority: 'high'
        ).create

        AnalyticsEvent.create(
          pfm_identity: user.reportable_identity,
          name: 'application-submitted',
          data: {
            response: 'pass'
          },
          source: 'ruby',
          target: 'mixpanel'
        )
        AccountApplicationMailer.approved(user, account: account).deliver
        convo =
          Conversation.create(
            subject: 'Welcome to Zeta! 👯‍♂️',
            helpdesk: true,
            chat_enabled: true,
            is_welcome: true,
            code: Conversation::PRODUCT_CODE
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

        msg_two =
          'If you have any questions about Zeta Joint Cards or need help setting up your account, please book your onboarding session [here](https://calendly.com/d/mztv-mgrx/zeta-joint-cards-onboarding).'

        Comment.create!(
          [
            {
              body: msg_one,
              creator: Admin.system_account,
              conversation: convo,
              skip_notifications: true
            },
            {
              body: msg_two,
              creator: Admin.system_account,
              conversation: convo,
              skip_notifications: true
            }
          ]
        )
      end

      def process_async
        process
      end

      def title
        'Welcome to Zeta Joint Cards 🎉'
      end

      def body
        "We can’t wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
      end

      def push_body
        'We can’t wait to make your life a whole lot easier.'
      end
    end
  end
end
