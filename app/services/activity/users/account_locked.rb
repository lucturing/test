module Activity
  module Users
    class AccountLocked < Activity::Base
      EVENT = 'user_account_locked'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        notify_team
        notify_user
      end

      def notify_user
        existing_locked_convo =
          account.users.map do |u|
            u.conversations.find_by(code: Conversation::LOCKED_CODE)
          end

        primary = account.users.first
        parnter = primary.partner

        msg =
          "Hi #{
            user.first_name
          } and #{user.partner.first_name}, your Zeta Joint Card account has been locked and you will no longer be able to use your account and any debit cards for that account."
        if existing_locked_convo
          Comment.create(
            body: msg,
            creator: Admin.system_account,
            conversation: existing_locked_convo
          )
        else
          convo =
            Conversation.create(
              subject: Conversation::LOCKED_SUBJECT,
              helpdesk: true,
              chat_enabled: true,
              code: Conversation::LOCKED_CODE
            )

          account.users.map do |u|
            convo.user_conversations.create(user_id: u.id)
          end

          Comment.create(
            body: msg,
            creator: Admin.system_account,
            conversation: convo
          )
        end
      end

      def notify_team
        SlackNotifier.send(
          "Users ##{user.id} and ##{user.partner.id} with Account ##{
            account.id
          } has just been locked. https://jarvis.askzeta.com/users/show?id=#{
            user.id
          }",
          eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
        )
      end

      def process_async
        process # no need for async
      end
    end
  end
end
