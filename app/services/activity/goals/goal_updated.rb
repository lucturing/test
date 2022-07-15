module Activity
  module Goals
    class GoalUpdated < Activity::Base
      include ApplicationHelper
      EVENT = 'goal_target_date_and_or_target_amount_updated'

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def process
        return unless goal
        return unless user.partner.push_partner_alerts

        title = "Your #{goal.nickname} goal updated 🏆."

        body =
          "#{user.first_name} updated your goal, amount to $#{cents_to_dollars(goal.target_amount_in_cents)} by #{goal.target_date.strftime('%b/%d/%Y')}"

        binding.pry

        PushNotifications::Creator.new(
          user: user.partner,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'goals'),
          priority: 'high'
        ).create
      end

      def process_async
        process
      end
    end
  end
end
