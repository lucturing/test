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
        return unless balance_presenters.present?

        send_overdrawns if overdrawn_presenters.present?
        send_low_balances if low_balance_presenters.present?
        send_low_brs if low_br_presenters.present?

        send_normal_update if normal_presenters.present?
      end

      private

      def collect_objects
        @push_events = []
        accounts =
          user
            .team_memberships
            .where(push_balance_updates: true)
            .map(&:team)
            .map(&:accounts)
            .flatten
            .reject(&:closed?)
            .sort_by(&:created_at)
        @balance_presenters =
          accounts.map do |account|
            # within 8 hours is good enough - webhooks are pretty active.
            if account.last_balance_updates_at &&
                 account.last_balance_updates_at.before?(8.hours.ago)
              account.update_from_tp
            elsif account.last_balance_updates_at.nil?
              account.update_from_tp
            end
            ::Accounts::BalancePresenter.new(account: account)
          end
        @low_balance_presenters = []
        @low_br_presenters = []
        @overdrawn_presenters = []
        @normal_presenters = []

        balance_presenters.map do |bp|
          unless bp.account.team&.push_updates_to?(
                   user: user,
                   type: :push_balance_updates
                 )
            next
          end
          s = bp.balance_state
          if s == 'overdrawn'
            @overdrawn_presenters << bp
          elsif s == 'low'
            cache = low_balance_cache(bp.account.id)
            next if cache.value == 'true'

            cache.set(true)
            @low_balance_presenters << bp
          elsif s == 'low_bill_reserve'
            cache = low_balance_cache(bp.account.id)
            next if cache.value == 'true'

            cache.set(true)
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
              if p.account.team.present?
                "Team #{p.account.team.name.possessive} account"
              else
                'your account'
              end
            end
          body =
            "Please transfer $#{cents_to_dollars(p.balance.abs)} into your account to bring #{target} positive. If you need help, message your Concierge."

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
          title = '⚠️ Low Balance Alert'
          body =
            if p.account.individual?
              "Your personal account's balance is under $40. Top up your account."
            else
              "Team #{p.account.team&.name&.possessive || ''} balance is under $40. Top up your account."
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
        end
      end

      def send_low_brs
        event = 'low_bill_reserve_update'
        low_br_presenters.map do |p|
          single_bill = p.underfunded_bills.one?
          team_name =
            if p.account.individual?
              'your personal account'
            else
              "Team #{p.account.team.name}"
            end

          title = 'Action Recommended: Low bill reserve 🚨'

          body =
            if single_bill
              underfunded_bill = p.underfunded_bills.first
              "We estimate your #{
                underfunded_bill.next_unpaid_due_date.to_fs(:month_and_day)
              } #{underfunded_bill.name} bill on #{
                team_name
              } will be short. Tap to add funds."
            else
              "Based on our analysis, #{
                team_name
              } might be short on a few bill payments. Tap for more info."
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
                  .merge(grouping: 'bill_reserve', account_id: p.account.id),
              no_rollup: true,
              priority: 'high'
            ).create
        end
      end

      def todays_greeting
        @todays_greeting ||= GREETINGS[Date.current.day % GREETINGS.length]
      end

      def send_normal_update
        title = "#{todays_greeting} #{user.first_name}"
        body =
          if normal_presenters.one?
            pref =
              user.balance_preference_for(normal_presenters.first.account.team)
            case pref
            when User::BALANCE_PREFERENCES.AVAILABLE_TO_SPEND
              "Your available to spend balance is #{
                cents_to_dollars_string(
                  normal_presenters.first.available_checking_balance
                )
              }."
            when User::BALANCE_PREFERENCES.BALANCE
              "Your balance is #{
                cents_to_dollars_string(normal_presenters.first.balance)
              }."
            else
              "Your available to spend balance is #{
                cents_to_dollars_string(
                  normal_presenters.first.available_checking_balance
                )
              }."
            end
          else
            lines = ['Here are your balance updates:']
            normal_presenters.map do |bp|
              pref = user.balance_preference_for(bp.account.team)
              show_account_balance = pref == User::BALANCE_PREFERENCES.BALANCE
              lines <<
                "#{bp.account.team.name} #{
                  show_account_balance ? 'balance' : 'available to spend'
                }: #{
                  cents_to_dollars_string(
                    if show_account_balance
                      bp.balance
                    else
                      bp.available_checking_balance
                    end
                  )
                }"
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

      def low_balance_cache(account_id)
        Caching::SimpleValue.new(
          "low_balance_alerted.#{account_id}",
          expire_in: 36.hours
        )
      end
    end
  end
end
