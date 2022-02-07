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

        msg_one = <<~MSG_ONE
          ### MEET YOUR ZETA CONCIERGE

          Hi #{
          user.first_name
        }, so excited to be a part of your financial journey! It's my goal to answer any questions you may have and help you get the most out of Zeta.
          
          You can message me if you get stuck or are curious about how something works. I'll check in with you from time to time to see how things are going and can even do an onboarding session to help you and #{
          user.partner&.first_name || 'your partner'
        } get acquainted with Zeta. Feel free to say hi back. 👋🏾
        MSG_ONE

        msg_two = <<~MSG_TWO
          ### Take the tour
          Get started with an overview of how the app works
        MSG_TWO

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
              skip_notifications: true,
              link_target: onboarding_link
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

      def onboarding_link
        ENV.fetch(
          'ONBOARDING_LINK',
          'https://www.youtube.com/watch?v=yxcf3QBvde8&list=PL-cJUdB-RrxuiRIFe9YENkoGscVmM5JJ9'
        )
      end
    end
  end
end
