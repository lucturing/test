module Activity
  module Transactions
    class NewTransaction < Activity::Base
      include ApplicationHelper

      EVENT = 'new_transaction'

      def transaction
        @transaction ||= Tran.find(meta['id'])
      end

      def process
        unless transaction && transaction.amount_in_cents != 0 &&
                 transaction.archived_at.nil? &&
                 transaction.occurred_at > 24.hours.ago
          return
        end
        if team.push_updates_to?(user: user, type: :push_new_charges)
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'transaction',
                team_id: transaction.account&.team&.id
              ),
            no_rollup: true,
            priority: 'high',
            deliver_now: true
          ).create
        end
      end

      def process_async
        wait_until =
          if transaction.credit? &&
               transaction.transfer&.completion_estimate.present?
            transaction.transfer.completion_estimate.beginning_of_day
          else
            10.seconds.from_now
          end

        Activity::AsyncProcessJob
          .set(wait_until: wait_until)
          .perform_later(activity_event_id: id)
      end

      def title
        transaction.name
      end

      def team
        @team ||= transaction.account.team
      end

      def body
        name =
          if transaction.account.individual?
            'Personal account'
          else
            "Team #{transaction.account.team.name}"
          end
        "#{cents_to_dollars_string(transaction.amount_in_cents, include_plus: true)}#{user.teams.active.count > 1 ? "\n(#{name})" : nil}"
      end
    end
  end
end
