module Activity
  module Referrals
    class ReferralConverted < Activity::Base
      include ApplicationHelper

      EVENT = 'referral_converted'

      def process
        return if previous_event_processed?

        ReferralMailer.converted(recipient: user, log: log).deliver

        title = "🙌 #{log.referred_name} just signed up using your link."
        body =
          'You’ll get your referral bonus once they finish setting up their account and direct deposit.'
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
          .exists?(user: user, event: event, event: EVENT)
      end

      def log
        @log ||= ReferralLog.find_by(id: meta['id'])
      end
    end
  end
end
