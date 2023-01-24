module Activity
  module Goals
    class MilestoneReached < Activity::Base
      include ApplicationHelper
      EVENT = 'goal_milestone_reached'

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def account
        @account ||= goal.account
      end

      def process
        return unless goal && triggered_by_deposit?
        return if goal.skip_milestone_notifications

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
          body: push_body,
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'goals',
              alert_id: alert.id,
              team_id: goal&.account&.team&.id
            )
        ).create
      end

      def title
        if account.joint?
          "Congrats Team #{account.team.name} you're super savers! 👏"
        elsif account.individual?
          "You're killing those goals!👏🏽"
        end
      end

      def push_body
        if account.joint?
          partners = account.users.reject { |u| u.id == user.id }
          "#{(['You'] + partners.map(&:first_name)).to_sentence(last_word_connector: ' & ')} have saved #{goal.funded_perc}% of your #{goal.nickname} goal."
        elsif account.individual?
          "You’ve saved #{goal.funded_perc}% of your personal #{goal.nickname} goal 🎉. "
        end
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
          elsif source.transfer.creator_id.in?(user.me_and_partners.map(&:id))
            source.transfer.creator&.first_name || 'Your partner'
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
