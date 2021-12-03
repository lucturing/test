module Activity
  module Transactions
    class NewTransaction < Activity::Base
      include ApplicationHelper

      EVENT = 'new_transaction'

      def transaction
        @transaction ||= Tran.find(meta['id'])
      end

      def process
        if user.push_new_charges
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
            priority: 'high'
          ).create
        end

        if user.push_balance_updates
          ::CategoryTrackings::Tracker.new(
            user: user,
            account: transaction.account,
            category: transaction.category
          ).process
        end
      end

      def process_async
        if transaction.credit? &&
             transaction.transfer&.completion_estimate.present?
          Activity::AsyncProcessJob
            .set(
              wait_until:
                transaction.transfer.completion_estimate.beginning_of_day
            )
            .perform_later(activity_event_id: id)
        else
          process
        end
      end

      def title
        transaction.name.truncate(22)
      end

      def body
        "#{cents_to_dollars_string(transaction.amount_in_cents, include_plus: true)}\n#{
          transaction.display_date.strftime('%b %d')
        }"
      end
    end
  end
end
