module Activity
  module Goals
    class MilestoneReached < Activity::Base
      include ApplicationHelper
      EVENT = 'goal_milestone_reached'

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def process
        return unless goal
        title =
          "You and #{
            user.partner&.first_name || 'your partner'
          } are super savers!"
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: EVENT,
            source: goal
          )
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body:
            "You saved #{goal.funded_perc}% of your #{goal.nickname} goal 🎉.",
          event: EVENT,
          meta: meta.merge(grouping: 'goals', alert_id: alert.id)
        ).create
      end

      def alert_body
        source = goal.goal_ledger_items.order(created_at: :desc).first&.source

        body =
          "You've saved #{goal.funded_perc}% of your #{goal.nickname} goal 🎉."

        if source && source.credit? && source.transfer
          if source.transfer.creator_id == user.id
            "You deposited #{
              cents_to_dollars_string source.amount_in_cents
            } to #{goal.nickname} which means you've saved #{
              goal.funded_perc
            }% of your goal 🎉."
          elsif source.transfer.creator_id == user.partner&.id
            "#{user.partner&.first_name || 'Your partner'} deposited #{
              cents_to_dollars_string source.amount_in_cents
            } to #{goal.nickname} which means you've saved #{
              goal.funded_perc
            }% of your goal 🎉."
          else
            ''
          end
        else
          "You've saved #{goal.funded_perc}% of your #{goal.nickname} goal 🎉."
        end
      end

      def process_async
        process
      end
    end
  end
end
