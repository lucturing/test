module Activity
  module Users
    class AccountUnlocked < Activity::Base
      EVENT = 'user_account_unlocked'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        user.update(locked_at: nil, locked_by: nil)
        user.cards.map do |card|
          next unless card.locked_by_account.present?
          card.update(status: 'active', locked_by_account_at: nil)
        end
        SlackNotifier.send(
          "User ##{user.id} with Account ##{
            account.id
          } has just been unlocked. https://jarvis.askzeta.com/users/show?id=#{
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
