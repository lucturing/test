module Activity
  module Goals
    class GoalUpdated < Activity::Base
      include ApplicationHelper
      EVENT = 'goal_target_date_and_or_target_amount_updated'

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def account
        @account ||= goal.account
      end

      def goal_name
        goal.nickname
      end

      def title
        "Your #{goal_name} goal updated 🏆."
      end

      def body
        body =
          if goal.target_amount_in_cents.present?
            if goal.target_date.present?
              "#{user.first_name} updated your #{goal_name} goal. Your target amount is now $#{cents_to_dollars(goal.target_amount_in_cents)} by #{goal.target_date.strftime('%b %d, %Y')}"
            else
              "#{user.first_name} updated your #{goal_name} goal. Your target amount is now $#{cents_to_dollars(goal.target_amount_in_cents)}"
            end
          elsif goal.target_date.present?
            "#{user.first_name} updated your #{goal_name} goal. Your target date is #{goal.target_date.strftime('%b %d, %Y')}"
          else
            "#{user.first_name} updated your #{goal_name} goal."
          end
        body
      end

      def process
        return unless goal
        unless account.team.push_updates_to?(
                 user: user,
                 type: :push_partner_alerts
               )
          return
        end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            source: goal,
            event: EVENT,
            meta: meta.merge(grouping: 'goals'),
            team: account.team
          )

        account
          .team
          .members
          .where.not(id: user.id)
          .map do |p|
            PushNotifications::Creator.new(
              user: p,
              title: title,
              body: body,
              event: EVENT,
              no_rollup: true,
              meta:
                meta.merge(
                  grouping: 'goals',
                  alert_id: alert.id,
                  goal_id: goal.id,
                  team_id: account.team&.id
                ),
              priority: 'high'
            ).create
          end
      end

      def process_async
        process
      end
    end
  end
end
