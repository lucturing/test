module Activity
  module Goals
    class TargetReached < Activity::Base
      include ApplicationHelper
      EVENT = 'goal_target_reached'

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def account
        @account ||= goal.account
      end

      def process
        return unless goal
        return if Alert.where(user: user, event: EVENT, meta: meta).exists?

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: EVENT,
            meta: meta,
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
              'grouping' => 'goal_complete',
              :alert_id => alert.id,
              :team_id => goal&.account&.team&.id
            ),
          priority: 'high'
        ).create
      end

      def title
        if account.joint?
          "Go Team #{account&.team&.name} go 🥳!"
        elsif account.individual?
          'Congrats (and the crowd goes wild) 📣 🙌🏼'
        end
      end

      def push_body
        if account.joint?
          last_credit =
            goal
              .ledger_items
              .where.not(credit_amount_in_cents: 0)
              .order(:created_at)
              .last

          amount = last_credit&.credit_amount_in_cents
          who_credited =
            if last_credit&.source.is_a?(Tran)
              if last_credit&.source&.transfer
                last_credit.source.transfer.creator
              else
                last_credit&.source&.owner
              end
            end

          "#{who_credited ? who_credited.first_name : 'Your team'} deposited #{cents_to_dollars_string(amount)} to #{goal.nickname} which means you've reached your goal!"
        elsif account.individual?
          "You hit your personal #{goal.nickname} goal. Nice work!"
        end
      end

      def alert_body
        source = goal.ledger_items.order(created_at: :desc).first&.source

        if source && source.is_a?(Tran) && source.credit? && source.transfer
          if source.transfer.creator_id == user.id
            "You deposited #{
              cents_to_dollars_string source.amount_in_cents
            } to #{goal.nickname} which means you've reached your goal!"
          elsif source.transfer.creator_id.in?(user.me_and_partners.map(&:id))
            "#{source.transfer.creator.first_name} deposited #{
              cents_to_dollars_string source.amount_in_cents
            } to #{goal.nickname} which means you've reached your goal!"
          else
            ''
          end
        else
          "#{(['You'] + goal.account.owners.where.not(id: user.id).map(&:first_name)).to_sentence(last_word_connector: ' & ')} have reached your #{goal.nickname} goal!"
        end
      end

      def process_async
        process
      end
    end
  end
end
