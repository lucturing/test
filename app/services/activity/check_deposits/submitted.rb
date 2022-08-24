module Activity
  module CheckDeposits
    class Submitted < Activity::Base
      include ApplicationHelper
      EVENT = 'check_deposit_submitted'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        return if user.id == deposit.creator.id

        deposit
          .account
          .users
          .each do |u|
            CheckDepositMailer.submitted(check_deposit: deposit, user: u)
              .deliver
            if deposit.creator_id != u.id && u.push_partner_alerts
              title = "#{deposit.creator.first_name} deposited a check 🏦"
              PushNotifications::Creator.new(
                user: user,
                title: title,
                body:
                  "We'll let you know when it arrives (usually around 3 business days).",
                event: EVENT,
                meta:
                  meta.merge(
                    grouping: 'check_deposit',
                    team_id: deposit&.account&.team&.id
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
