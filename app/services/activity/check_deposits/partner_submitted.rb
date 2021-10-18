module Activity
  module CheckDeposits
    class PartnerSubmitted < Activity::Base
      EVENT = 'check_deposit_partner_submitted'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        title = "#{deposit.creator.first_name} deposited a check 🏦"
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle:
              "We'll let both of you know when it arrives (usually around 3 business days)",
            event: EVENT,
            expires_at: 5.days.from_now,
            team: deposit.account.team
          )

        if user.push_partner_alerts
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: "We'll let you both know when it arrives.",
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'goals',
                alert_id: alert.id,
                team_id: deposit&.account&.team&.id
              )
          ).create
        end
      end

      def process_async
        process
      end
    end
  end
end
