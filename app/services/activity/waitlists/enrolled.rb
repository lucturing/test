module Activity
  module Waitlists
    class Enrolled < Activity::Base
      EVENT = 'waitlist_enrolled'

      def waitlist_signup
        @waitlist_signup ||=
          WaitlistSignup.find_by(id: meta['waitlist_signup_id'])
      end

      def process
        return false unless waitlist_signup

        title = "Automation+ you're on the list ⏳"

        deliverable_meta =
          meta.merge(
            grouping: 'waitlists',
            team_id: waitlist_signup.member_id,
            waitlist: waitlist_signup.waitlist.name
          )
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle:
              "#{waitlist_signup.creator&.first_name} added Team #{waitlist_signup.member.name} to the waitlist. This feature is in high demand and you'll get access shortly.",
            event: EVENT,
            meta: deliverable_meta,
            expires_at: 2.weeks.from_now,
            team: waitlist_signup.member
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body:
            "#{waitlist_signup.creator&.first_name} added Team #{waitlist_signup.member.name} to the waitlist. Tap here to learn more.",
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta.merge(alert_id: alert.id)
        ).create
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
