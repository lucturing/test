module Activity
  module Transactions
    class ConflictingCardRule < Activity::Base
      include ApplicationHelper

      EVENT = 'conflicting_card_rule'

      def transaction
        @transaction ||= Tran.find(meta['id'])
      end

      def process
        unless transaction&.card.present? && transaction.account.team.present?
          return false
        end
        if transaction.account.team.push_updates_to?(
             user: user,
             type: :push_new_charges
           )
          PushNotifications::Creator.new(
            user: user,
            title: 'Action recommended',
            body:
              "Your #{transaction.name} transaction for card #{transaction.card.last_four} had conflicting rules. Your card rule was applied.",
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'transaction',
                team_id: transaction.account&.team&.id
              ),
            no_rollup: true,
            priority: 'high'
          ).create
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
