module Activity
  module CheckDeposits
    class PartnerDepositError < Activity::Base
      include ApplicationHelper
      EVENT = 'partner_deposit_error'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        return if user == deposit.creator
        alert =
          Alert.create(
            user: user,
            title: 'Alert: Check image error',
            subtitle: body,
            event: EVENT,
            source: deposit,
            meta: meta.merge(grouping: 'check_deposit'),
            team: deposit.account.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: 'Alert: Check image error',
          body:
            "#{
              deposit.creator.first_name.possessive
            } check image needs to be re-sent",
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
        "There was an error with #{deposit.creator.first_name.possessive} $#{
          cents_to_dollars(deposit.amount_in_cents)
        } check image."
      end
    end
  end
end
