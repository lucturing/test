module Activity
  module Goals
    class TargetReached < Activity::Base
      EVENT = 'goal_target_reached'

      def process
        goal = user.goals.find_by(id: meta['id'])
        return unless goal
        return if Alert.where(user: user, event: EVENT, meta: meta).exists?

        PushNotifications::Creator.new(
          user: user,
          title: 'Congratulations. You made it 🥳',
          body:
            "#{goal.nickname} goal is at #{
              goal.funded_perc
            }%. Tap to celebrate with #{
              user.partner&.first_name || 'your partner'
            }.",
          event: EVENT,
          meta: meta.merge('grouping' => 'goal_complete')
        ).create

        Alert.create(
          user: user,
          title: "You made it! #{goal.nickname} is at #{goal.funded_perc}%.",
          subtitle:
            "Click to celebrate with #{
              user.partner&.first_name || 'your partner'
            }",
          event: EVENT,
          meta: meta,
          source: goal
        )
      end

      def process_async
        process
      end
    end
  end
end
