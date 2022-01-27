module Activity
  module Referrals
    class ReferrerConvertedFull < Activity::Base
      include ApplicationHelper

      EVENT = 'referral_referrer_converted_full'

      def process
        return if previous_event_processed?

        ReferralMailer.referrer_converted_full(recipient: user, log: log)
          .deliver

        title = "Woohoo! #{log.referred_name} are set up on Zeta."
        body =
          "Look out for a #{cents_to_rounded_dollar_string(log.referrer_payout_in_cents)} referral bonus - landing in your account within a week 💸"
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

      def previous_event_processed?
        ActivityEvent
          .where("meta->>'id' = ?", meta['id'].to_s)
          .where.not(processed_at: nil)
          .exists?(user: user, event: EVENT)
      end

      def log
        @log ||= ReferralLog.find_by(id: meta['id'])
      end
    end
  end
end
