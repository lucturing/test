module Activity
  module Accounts
    class BalanceUpdate < Activity::Base
      include ApplicationHelper

      EVENT = 'balance_update'
      GREETINGS = [
        '👯 Cheers',
        '☀️ Morning',
        '🐴 Howdy',
        '🍳 What’s up',
        '👋 Hello',
        '📯 Greetings',
        '🛎️ Hi',
        '🥐 Bonjour',
        '✨ Good day',
        '🌹 Konnichiwa',
        '🕯️ Hi-ya',
        '🌈 Holler',
        '☕ Hola',
        '🎈 G’day',
        '😸 Salutations',
        '🐨 Ahoy mate',
        '🧃 Sup',
        '🪅 Ola',
        '🍭 Hey',
        '⚓️ Ahoy'
      ].freeze

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        if user.push_balance_updates
          PushNotifications::Creator.new(
            user: user,
            title: "#{todays_greeting} #{user.first_name}",
            body:
              "Your available to spend balance is $#{
                cents_to_dollars(meta['balance'])
              }.",
            event: EVENT,
            meta: meta.merge(grouping: 'overview', team_id: account.team&.id),
            no_rollup: true,
            priority: 'high'
          ).create
        end
      end

      def process_async
        process
      end

      def todays_greeting
        GREETINGS[Date.current.day % GREETINGS.length]
      end
    end
  end
end
