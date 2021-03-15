module Activity
  module Goals
    class TargetReached < Activity::Base
      include ApplicationHelper
      EVENT = 'goal_target_reached'

      def goal
        @goal ||= user.goals.find_by(id: meta['id'])
      end

      def process
        return unless goal
        return if Alert.where(user: user, event: EVENT, meta: meta).exists?

        alert =
          Alert.create(
            user: user,
            title: 'Congrats, you made it! 🥳',
            subtitle: alert_body,
            event: EVENT,
            meta: meta,
            source: goal
          )

        PushNotifications::Creator.new(
          user: user,
          title: 'Congrats, you made it! 🥳',
          body:
            "#{goal.nickname} goal is at #{
              goal.funded_perc
            }%. Tap to celebrate with #{
              user.partner&.first_name || 'your partner'
            }.",
          event: EVENT,
          meta: meta.merge('grouping' => 'goal_complete', alert_id: alert.id)
        ).create
      end

      def alert_body
        source = goal.goal_ledger_items.order(created_at: :desc).first&.source

        body =
          "#{goal.nickname} goal is at #{
            goal.funded_perc
          }%. Tap to celebrate with #{
            user.partner&.first_name || 'your partner'
          }. 🥂"

        if source && source.is_a?(Tran) && source.credit? && source.transfer
          if source.transfer.creator_id == user.id
            "You deposited #{
              cents_to_dollars_string source.amount_in_cents
            } to #{
              goal.nickname
            } which means you've reached your goal! Tap to celebrate with #{
              user.partner&.first_name || 'your partner'
            }. 🥂"
          elsif source.transfer.creator_id == user.partner&.id
            "#{user.partner&.first_name || 'Your partner'} deposited #{
              cents_to_dollars_string source.amount_in_cents
            } to #{
              goal.nickname
            } which means you've reached your goal! Tap to celebrate with #{
              user.partner&.first_name || 'your partner'
            }. 🥂"
          else
            ''
          end
        else
          "#{goal.nickname} goal is at #{
            goal.funded_perc
          }%. Tap to celebrate with #{
            user.partner&.first_name || 'your partner'
          }. 🥂"
        end
      end

      def process_async
        process
      end
    end
  end
end
