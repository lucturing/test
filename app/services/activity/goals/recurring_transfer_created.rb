module Activity
  module Goals
    class RecurringTransferCreated < Activity::Base
      EVENT = 'goal_recurring_transfer_created'

      def rt
        @rt ||= RecurringTransfer.find_by(id: meta['recurring_transfer_id'])
      end

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def process
        return unless goal
        return if rt.creator_id == user.id
        return unless rt.from_type == 'Goal' || rt.to_type == 'Goal'

        alert =
          Alert.create(
            user: user,
            title: "#{rt.creator.first_name} set up an auto-save 🏦",
            subtitle:
              "#{rt.creator.first_name} set up an auto-save for #{
                goal.nickname
              } goal.",
            event: EVENT,
            meta: meta.merge(grouping: 'goals'),
            source: goal,
            team: team
          )
        if team.push_updates_to?(user: user, type: :push_partner_alerts)
          title = "#{rt.creator.first_name} set up an auto-save 🏦"
          body =
            "#{rt.creator.first_name} set up an auto-save for #{
              goal.nickname
            } goal."

          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'goals',
                alert_id: alert.id,
                team_id: team&.id
              )
          ).create
        end
      end

      def process_async
        process
      end

      private

      def team
        @team ||= goal.account.team
      end
    end
  end
end
