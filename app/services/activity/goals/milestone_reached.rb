module Activity
  module Goals
    class MilestoneReached < Activity::Base
      EVENT = 'goal_milestone_reached'

      def process
        goal = user.goals.find_by(id: meta['id'])
        return unless goal

        PushNotifications::Creator.new(
          user: user,
          title: "You and #{user.partner&.first_name || 'your partner'} are super savers!",
          body: "You saved #{goal.funded_perc}% of your #{goal.nickname} goal 🎉.",
          event: EVENT,
          meta: meta.merge('grouping' => 'goals')
        ).create
      end

      def process_async
        process
      end
    end
  end
end
