module Activity
  module Goals
    class MilestoneReached < Activity::Base
      include ApplicationHelper
      EVENT = 'goal_milestone_reached'

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def process
        return unless goal && triggered_by_deposit?
        return if goal.skip_milestone_notifications
        title =
          "You and #{
            user.partner&.first_name || 'your partner'
          } are super savers! 👏"
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            meta: meta,
            event: EVENT,
            source: goal,
            team: goal.account.team
          )
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: 'Check out your goal progress!',
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'goals',
              alert_id: alert.id,
              team_id: goal&.account&.team&.id
            )
        ).create
      end

      def alert_body
        "#{depositor} deposited #{
          cents_to_dollars_string source.amount_in_cents
        } to #{goal.nickname} which means you've saved #{
          goal.funded_perc
        }% of your goal 🎉."
      end

      def depositor
        @depositor ||=
          if source.transfer.creator_id == user.id
            'You'
          elsif source.transfer.creator_id == user.partner&.id
            user.partner&.first_name || 'Your partner'
          end
      end

      def source
        @source ||= goal.ledger_items.order(created_at: :desc).first&.source
      end

      def triggered_by_deposit?
        source&.credit? && source&.transfer.present?
      end

      def process_async
        process
      end
    end
  end
end
