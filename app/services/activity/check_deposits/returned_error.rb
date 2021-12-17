module Activity
  module CheckDeposits
    class ReturnedError < Activity::Base
      include ApplicationHelper
      EVENT = 'check_deposit_returned'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        return unless user == deposit.creator

        deposit
          .deposit_account
          .users
          .where.not(id: user.id)
          .each do |partner|
            ActivityEvent.create(
              user: partner,
              event: Activity::CheckDeposits::PartnerDepositReturned::EVENT,
              meta: meta
            )
          end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle:
              "Your $#{
                cents_to_dollars(deposit.amount_in_cents)
              } check was returned by the issuing bank. Tap for more details.",
            event: EVENT,
            source: deposit,
            meta: meta.merge(grouping: 'check_deposit'),
            team: deposit.account.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: 'Tap for more details',
          event: event,
          meta:
            meta.merge(
              grouping: 'check_deposit',
              alert_id: alert.id,
              team_id: deposit&.account&.team&.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create

        CheckDepositMailer.error(check_deposit: deposit, user: user).deliver
      end

      def process_async
        process
      end

      def title
        '⚠️ Alert: Check deposit issue'
      end
    end
  end
end
