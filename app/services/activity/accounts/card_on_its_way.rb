module Activity
  module Accounts
    class CardOnItsWay < Activity::Base
      EVENT = 'account_card_on_its_way'

      def account
        @account ||= Account.find_by(id: meta['id'])
      end

      def process
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            expires_at: 5.days.from_now,
            team: account&.team,
            meta: meta
          )

        if user.device_tokens.active.present?
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            no_rollup: true,
            meta:
              meta.merge(
                grouping: 'physical_cards',
                alert_id: alert.id,
                team_id: account&.team&.id
              )
          ).create
        end

        CardMailer.sent(user: user, account: account).deliver
      end

      def title
        if account.joint?
          '💳  Made with Love 💳'
        elsif account.individual?
          'Be on the lookout  👀 📫'
        end
      end

      def body
        if account.joint?
          "Get excited! We're preparing your team #{account&.team&.name} Zeta card now. Look out for a white envelope over the next 7–14 business days."
        elsif account.individual?
          "Your personal account's debit card should arrive within the next 7–14 business days. Keep an eye out for that white envelope."
        end
      end

      def process_async
        process
      end
    end
  end
end
