module Activity
  module Accounts
    class Approved < Activity::Base
      EVENT = 'account_approved'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: push_body,
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'messages', team_id: account&.team&.id),
          priority: 'high'
        ).create

        AnalyticsEvent.create(
          user: user,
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
          Hi there! I'm Sam, the Zeta Concierge assigned to help with anything that you may need. I wanted to reach out and introduce myself. If you have questions, need help with your account, or just want budgeting advice, I'm here for you!

          Some of our new users have questions about funding the account, getting their debit cards, setting up a direct deposit, or creating a budget. If any of that applies to you, I'm happy to help. I can even set aside time to work with you 1:1.

          Feel free to say hi back. 👋🏽
        MSG_ONE

        Comment.create!(
          body: welcome_message,
          creator: Admin.system_account,
          conversation: convo,
          skip_notifications: true
        )
      end

      def process_async
        process
      end

      def title
        if account.joint?
          "Welcome to Team #{account.team&.name} 🎉"
        elsif account.individual?
          "Welcome #{user.first_name} 🎉"
        end
      end

      def body
        "We can't wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
      end

      def push_body
        if account.joint?
          "We can't wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
        elsif account.individual?
          "Your very own personal Zeta Account. We can't wait to make your life a whole lot easier."
        end
      end
    end
  end
end
