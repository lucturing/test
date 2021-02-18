module Activity
  module Users
    class AccountLocked < Activity::Base
      EVENT = 'user_account_locked'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        user.update(locked_at: Time.now.utc, locked_by: account)
        SlackNotifier.send(
          "User ##{user.id} with Account ##{
            account.id
          } has just been locked. https://jarvis.askzeta.com/users/show?id=#{
            user.id
          }",
          eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
        )
        if !user.conversations.where(code: Conversation::LOCKED_CODE).exists?
          convo =
            Conversation.create(
              subject: 'LOCKED ACCOUNT',
              helpdesk: true,
              chat_enabled: true,
              code: Conversation::LOCKED_CODE
            )
          convo.user_conversations.create(user_id: user.id)
          msg =
            "Hi #{
              user.first_name
            }, your Zeta Joint Card account has been locked and you will no longer be able to use your account and any debit cards for that account."
          comment =
            Comment.create(
              body: msg, creator: Admin.system_account, conversation: convo
            )
        end
      end

      def process_async
        process # no need for async
      end
    end
  end
end
