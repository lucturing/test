module Activity
  module Users
    class AccountLocked < Activity::Base
      EVENT = 'user_account_locked'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        user.update(locked_at: Time.now.utc, locked_by: account)
        user
          .cards
          .activated
          .map do |card|
            updater = Cards::Updater.new(card: card, user: user)
            updater.update_status(new_status: 'suspended')
            card.update(locked_by_account_at: Time.current)
          end
        SlackNotifier.send(
          "User ##{user.id} with Account ##{
            account.id
          } has just been locked. https://jarvis.askzeta.com/users/show?id=#{
            user.id
          }",
          eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
        )
        existing_locked_convo =
          user.conversations.find_by(code: Conversation::LOCKED_CODE)

        msg =
          "Hi #{
            user.first_name
          }, your Zeta Joint Card account has been locked and you will no longer be able to use your account and any debit cards for that account."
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
          convo.user_conversations.create(user_id: user.id)

          Comment.create(
            body: msg,
            creator: Admin.system_account,
            conversation: convo
          )
        end
      end

      def process_async
        process # no need for async
      end
    end
  end
end
