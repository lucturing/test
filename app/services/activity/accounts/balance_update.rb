module Activity
  module Accounts
    class BalanceUpdate < Activity::Base
      include ApplicationHelper

      EVENT = 'balance_update'
      GREETINGS = [
        '👯 Cheers',
        '☀️ Morning',
        '🐴 Howdy',
        "🍳 What's up",
        '👋 Hello',
        '📯 Greetings',
        '🛎️ Hi',
        '🥐 Bonjour',
        '✨ Good day',
        '🌹 Konnichiwa',
        '🕯️ Hi-ya',
        '🌈 Holler',
        '☕ Hola',
        "🎈 G'day",
        '😸 Salutations',
        '🐨 Ahoy mate',
        '🧃 Sup',
        '🪅 Ola',
        '🍭 Hey',
        '⚓️ Ahoy'
      ].freeze

      attr_reader :normal_presenters,
                  :overdrawn_presenters,
                  :low_balance_presenters,
                  :low_br_presenters,
                  :balance_presenters,
                  :push_events

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end

      def process
        collect_objects
        return unless user.push_balance_updates && balance_presenters.present?

        send_overdrawns if overdrawn_presenters.present?
        send_low_balances if low_balance_presenters.present?
        send_low_brs if low_br_presenters.present?

        send_normal_update if normal_presenters.present?
      end

      private

      def collect_objects
        @push_events = []
        @balance_presenters =
          user
            .accounts
            .not_closed
            .map do |account|
              ::Accounts::BalancePresenter.new(
                account: account,
                force_realtime: meta['force_realtime'] || true
              )
            end
        @low_balance_presenters = []
        @low_br_presenters = []
        @overdrawn_presenters = []
        @normal_presenters = []
        balance_presenters.map do |bp|
          s = bp.balance_state
          if s == 'overdrawn'
            @overdrawn_presenters << bp
          elsif s == 'low'
            @low_balance_presenters << bp
          elsif s == 'low_bill_reserve'
            @low_br_presenters << bp
          else
            @normal_presenters << bp
          end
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

          @push_events <<
            PushNotifications::Creator.new(
              user: user,
              title: title,
              body: body,
              event: 'overdrawn_reminder',
              meta:
                meta
                  .except('force_realtime')
                  .merge(grouping: 'overview', account_id: p.account.id),
              no_rollup: true,
              priority: 'high'
            ).create
        end
      end

      def send_low_balances
        event = 'low_balance_update'
        low_balance_presenters.map do |p|
          unless allow_send_for(event: 'low_balance_update', account: p.account)
            next
          end

          title = '⚠️ Low Balance Alert'
          body =
            if p.account.individual?
              "Your personal account's balance is under $40. Top up your account."
            else
              "Team #{p.account.team.name.possessive} balance is under $40. Top up your account."
            end

          unless user.alerts.where(event: event).active.present?
            Alert.create(
              user: user,
              title: title,
              subtitle: body,
              event: event,
              team: p.account.team
            )
          end

          @push_events <<
            PushNotifications::Creator.new(
              user: user,
              title: title,
              body: body,
              event: event,
              meta:
                meta
                  .except('force_realtime')
                  .merge(grouping: 'overview', account_id: p.account.id),
              no_rollup: true,
              priority: 'high'
            ).create
          Caching::Counter.new(user, scope: "#{event}_#{p.account.id}")
            .increment!
        end
      end

      def send_low_brs
        event = 'low_bill_reserve_update'
        low_br_presenters.map do |p|
          next unless allow_send_for(event: event, account: p.account)
          title = 'Action Recommended: Low bill reserve 🚨'
          body =
            if p.account.individual?
              "Add more funds to your personal account's reserve."
            else
              "Is now a good time to add more funds to Team #{p.account.team.name.possessive} account?"
            end
          unless user.alerts.where(event: event).active.present?
            Alert.create(
              user: user,
              title: title,
              subtitle: body,
              event: event,
              team: p.account.team
            )
          end
          @push_events <<
            PushNotifications::Creator.new(
              user: user,
              title: title,
              body: body,
              event: event,
              meta:
                meta
                  .except('force_realtime')
                  .merge(grouping: 'overview', account_id: p.account.id),
              no_rollup: true,
              priority: 'high'
            ).create
          Caching::Counter.new(user, scope: "#{event}_#{p.account.id}")
            .increment!
        end
      end

      def todays_greeting
        @todays_greeting ||= GREETINGS[Date.current.day % GREETINGS.length]
      end

      def send_normal_update
        normal_presenters.map do |bp|
          Caching::Counter.new(
            user,
            scope: "low_balance_update_#{bp.account.id}"
          ).reset!
          Caching::Counter.new(
            user,
            scope: "low_bill_reserve_update_#{bp.account.id}"
          ).reset!
        end

        title = "#{todays_greeting} #{user.first_name}"
        body =
          if normal_presenters.one?
            "Your available to spend balance is #{
              cents_to_dollars_string(
                normal_presenters.first.available_checking_balance
              )
            }."
          else
            lines = ['Your available to spend balances are']
            normal_presenters.map do |bp|
              lines <<
                "#{bp.account.team.name}: #{cents_to_dollars_string(bp.available_checking_balance)}"
            end
            lines.join("\n")
          end

        @push_events <<
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta: meta.except('force_realtime').merge(grouping: 'overview'),
            no_rollup: true,
            priority: 'high'
          ).create
      end

      def allow_send_for(event:, account:)
        counter = Caching::Counter.new(user, scope: "#{event}_#{account.id}")
        return false if counter.count >= 3
        last_alerted_at = user.alerts.where(event: EVENT).maximum(:created_at)
        return true unless last_alerted_at # last alert is older than a week ago.

        last_alerted_at < 1.week.ago
      end
    end
  end
end
