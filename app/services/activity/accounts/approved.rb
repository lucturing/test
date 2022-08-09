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

        convo =
          Conversation.create(
            subject: 'Welcome to Zeta! 👯‍♂️',
            helpdesk: true,
            chat_enabled: true,
            is_welcome: true,
            code: Conversation::PRODUCT_CODE
          )
        convo.user_conversations.create(user_id: user.id)

        welcome_message = <<~MSG_ONE
          **MEET YOUR ZETA CONCIERGE**
          Hi #{user.first_name}, so excited to be a part of your financial journey! It's my goal to answer any questions you may have and help you get the most out of Zeta.
          
          You can message me if you get stuck or are curious about how something works. Feel free to say hi back. 👋🏽
        MSG_ONE

        Comment.create!(
          [
            {
              body: welcome_message,
              creator: Admin.system_account,
              conversation: convo,
              created_at: 1.second.ago, # ensure ordering
              skip_notifications: true
            },
            {
              body: 'Take the tour',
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
        if account.joint?
          "Welcome to Team #{account&.team&.name} 🎉"
        elsif account.individual?
          "Welcome #{account.users.first.first_name} 🎉"
        end
      end

      def body
        "We can’t wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
      end

      def push_body
        if account.joint?
          "We can’t wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
        elsif account.individual?
          'Your very own personal Zeta Account. We can’t wait to make your life a whole lot easier.'
        end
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
