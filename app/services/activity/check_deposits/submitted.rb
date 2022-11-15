module Activity
  module CheckDeposits
    class Submitted < Activity::Base
      include ApplicationHelper
      EVENT = 'check_deposit_submitted'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        deposit
          .account
          .users
          .each do |u|
            CheckDepositMailer.submitted(check_deposit: deposit, user: u)
              .deliver

            next if user.id == deposit.creator.id
            team = deposit&.account&.team
            if team.push_updates_to?(user: u, type: :push_partner_alerts)
              title = "#{deposit.creator.first_name} deposited a check 🏦"
              body =
                "We'll let you know when it arrives (usually around 3 business days)."

              alert =
                Alert.create(
                  user: user,
                  title: title,
                  subtitle: body,
                  source: deposit,
                  event: EVENT,
                  meta: meta.merge(grouping: 'check_deposit'),
                  team: team
                )

              PushNotifications::Creator.new(
                user: user,
                title: title,
                body: body,
                event: EVENT,
                meta:
                  meta.merge(
                    grouping: 'check_deposit',
                    team_id: team&.id,
                    alert_id: alert.id
                  )
              ).create
            end
          end
      end

      def process_async
        process
      end
    end
  end
end
