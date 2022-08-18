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

      attr_reader :overdrawn_presenters,
                  :low_balance_presenters,
                  :low_br_presenters,
                  :balance_presenters

      def after_initialize
        @balance_presenters =
          user
            .accounts
            .not_closed
            .map do |account|
              ::Accounts::BalancePresenter.new(
                account: account,
                force_realtime: true
              )
            end
        low_balance_presenters = []
        low_br_presenters = []
        overdrawn_presenters = []
        balance_presenters.map do |bp|
          s = bp.balance_state
          if s == 'overdrawn'
            @overdrawn_presenters << bp
          elsif s == 'low'
            @low_balance_presenter << bp
          elsif s == 'low_bill_reserve'
            @low_br_presenter << bp
          end
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end

      def process
        return unless user.push_balance_updates && balance_presenters.present?

        if overdrawn_presenters.present?
          send_overdrawns
        elsif low_balance_presenters.present?
          send_low_balances
        elsif low_br_presenters.present?
          send_low_brs
        else
          send_normal_update
        end
      end

      def send_overdrawns
        overdrawn_presenters.map do |p|
          title = '⚠️ Alert: Negative account balance'
          target =
            if p.account.individual?
              'your account'
            else
              "Team #{p.account.team.name.possessive} account"
            end
          body =
            "Please transfer $#{cents_to_dollars(p.balance.abs)} into your account to bring your account positive. If you need help, message your Concierge."

          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: 'overdrawn_reminder',
            meta: meta.merge(grouping: 'overview'),
            no_rollup: true,
            priority: 'high'
          ).create
        end
      end

      def send_low_balances
        overdrawn_presenters.map do |p|
          title = '⚠️ Low Balance Alert'
          body =
            if p.account.individual?
              "Your personal account's balance is under $40. Top up your account."
            else
              "Team #{p.account.team.name.possessive} balance is under $40. Top up your account."
            end
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: 'low_balance_update',
            meta: meta.merge(grouping: 'overview'),
            no_rollup: true,
            priority: 'high'
          ).create
        end
      end

      def send_low_brs
        overdrawn_presenters.map do |p|
          title = 'Action Recommended: Low bill reserve 🚨'
          body =
            if p.account.individual?
              "Add more funds to your personal account's reserve."
            else
              "Is now a good time to add more funds to Team #{p.account.team.name.possessive} account?"
            end

          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: 'low_bill_reserve_update',
            meta: meta.merge(grouping: 'overview'),
            no_rollup: true,
            priority: 'high'
          ).create
        end
      end

      def send_normal_update
        title =
          "#{GREETINGS[Date.current.day % GREETINGS.length]} #{user.first_name}"
        body =
          if balance_presenters.one?
            "Your available to spend balance is #{
              cents_to_dollars_string(
                balance_presenters.first.available_checking_balance
              )
            }."
          else
            lines = ['Your available to spend balances are']
            balance_presenters.map do |bp|
              lines <<
                "#{bp.account.team.name}: #{cents_to_dollars_string(bp.available_checking_balance)}"
            end
            lines.join("\n")
          end

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: meta.merge(grouping: 'overview'),
          no_rollup: true,
          priority: 'high'
        ).create
      end
    end
  end
end
