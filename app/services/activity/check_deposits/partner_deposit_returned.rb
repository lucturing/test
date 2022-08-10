module Activity
  module CheckDeposits
    class PartnerDepositReturned < Activity::Base
      include ApplicationHelper
      EVENT = 'partner_deposit_returned'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        return if user == deposit.creator
        alert =
          Alert.create(
            user: user,
            title: '⚠️ Alert: Check deposit issue',
            subtitle: body,
            event: EVENT,
            source: deposit,
            meta: meta.merge(grouping: 'check_deposit'),
            team: deposit.account.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: 'Alert: Check deposit issue',
          body: 'Tap for more details.',
          event: event,
          meta:
            meta.merge(
              grouping: 'check_deposit',
              alert_id: alert.id,
              team_id: deposit&.account&.team&.id
            )
        ).create
      end

      def process_async
        process
      end

      def body
        "#{deposit.creator.first_name.possessive} $#{
          cents_to_dollars(deposit.amount_in_cents)
        } check was returned. Tap for more details."
      end
    end
  end
end
