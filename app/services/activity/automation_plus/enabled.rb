module Activity
  module AutomationPlus
    class Enabled < Activity::Base
      EVENT = 'automation_plus_enabled'

      def team
        @team ||= user.teams.find_by(id: meta['team_id'])
      end

      def feature_access
        @feature_access ||= FeatureAccess.find_by(id: meta['feature_access_id'])
      end

      def waitlist_signup
        @waitlist_signup ||=
          WaitlistSignup.find_by(
            member: team,
            waitlist: Waitlist.find_by(name: Waitlist.names[:automation_plus])
          )
      end

      def process
        unless !team.archived? && waitlist_signup.present? &&
                 feature_access.enabled?
          return false
        end

        deliverable_meta = meta.merge(grouping: 'zetaplus')
        alert =
          Alert.create(
            user: user,
            title: 'Welcome to Automation+ 🦾',
            subtitle:
              "Team #{team.name}, your free trial starts today! Set up your automation and set your finances on autopilot.",
            event: EVENT,
            meta: deliverable_meta,
            expires_at: 30.days.from_now,
            team: team
          )

        PushNotifications::Creator.new(
          user: user,
          title: 'Your free trial starts today. 🦾',
          body: 'Automation+ is now enabled! Tap here to get started.',
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: deliverable_meta.merge(alert_id: alert.id)
        ).create

        unless waitlist_signup
                 .metadata
                 .values_at('groupType', 'plan', 'pricing')
                 .all?(&:present?)
          ErrorLog.create(
            message:
              'Cannot send Automation+ enabled email without plan and pricing information.',
            location: 'Activity::AutomationPlus::Enabled#process',
            source: feature_access,
            data: {
              waitlist_signup_id: waitlist_signup.id,
              metadata: waitlist_signup.metadata,
              user_id: user.id,
              team_id: team.id,
              feature_access_id: feature_access.id
            }
          )
          return false
        end

        AutomationPlusMailer.enabled(
          user: user,
          feature_access: feature_access,
          group_type: waitlist_signup.metadata['groupType'],
          plan: waitlist_signup.metadata['plan'],
          pricing: waitlist_signup.metadata['pricing']
        ).deliver_later
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
