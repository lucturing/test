module Activity
  module Accounts
    class AccountNotYetFunded < Activity::Base
      include ApplicationHelper

      EVENT = 'account_not_yet_funded'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            team: account&.team
          )

        if user.push_tokens.present?
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta
                .except('days_since_open')
                .merge(
                  grouping: 'overview',
                  alert_id: alert.id,
                  team_id: account&.team&.id
                )
          ).create
        else
          already_received =
            user
              .email_logs
              .where(mailer_class: 'AccountMailer', mailer: 'fund_account')
              .exists?
          AccountMailer.fund_account(user: user).deliver unless already_received
        end
      end

      def process_async
        process
      end

      private

      def title
        days_since_open = meta['days_since_open']

        if days_since_open == 2
          'Ready To Take the Plunge Together? 💚'
        elsif days_since_open == 5
          'You’re almost there...'
        elsif days_since_open == 12
          'Don’t miss out on the full experience:'
        else
          'Fund your account'
        end
      end

      def body
        days_since_open = meta['days_since_open']

        if days_since_open == 2
          'Fund your Zeta account to get your Joint Cards.'
        elsif days_since_open == 5
          'Tap to fund your Zeta Joint account'
        elsif days_since_open == 12
          'Fund your account and get your Zeta Joint Cards'
        else
          'Tap here to get started funding your Zeta account'
        end
      end
    end
  end
end
