module Activity
  module Users
    class AccountUnlocked < Activity::Base
      EVENT = 'user_account_unlocked'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        user.update(locked_at: nil, locked_by: nil)
        cards =
          user
            .cards
            .where(account: account, status: 'suspended')
            .where.not(locked_by_account_at: nil)
        cards.map do |card|
          updater = Cards::Updater.new(card: card, user: user)
          updater.update_status(new_status: 'active')
          card.update(locked_by_account_at: nil)

          SystemLog.create(
            context: 'info',
            event: 'card_reactivated',
            message: 'Card reactivated from account unlock',
            object: card
          )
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
