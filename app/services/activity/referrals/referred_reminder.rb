module Activity
  module Referrals
    class ReferredReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'referrer_reminder'

      def process
        title =
          "Reminder: #{cents_to_rounded_dollar_string(log.referred_payout_in_cents)} Cash Bonus Pending 💵"
        body =
          "Don't forget to set up your direct deposit to get your referral bonus from #{log.referrer_name}"
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: meta,
            team: user.accounts.not_closed.last&.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          meta:
            meta.merge(
              alert_id: alert.id,
              team_id: user.accounts.not_closed.last&.team&.id
            )
        ).create
      end

      def process_async
        process
      end

      private

      def log
        @log ||= ReferralLog.find_by(id: meta['id'])
      end
    end
  end
end
