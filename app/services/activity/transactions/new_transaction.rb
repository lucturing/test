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

        if transaction.refund?
          account.owners.each do |owner|
            TransactionMailer.refund(user: owner, transaction: transaction)
              .deliver_later
          end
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
        @team ||= account.team
      end

      def account
        @account ||= transaction.account
      end

      def team_name
        if transaction.account.individual?
          if transaction.refund? || transaction.is_push_to_card? ||
               (
                 transaction.amount_in_cents.negative? &&
                   transaction.card.present?
               )
            'your personal account'
          else
            'Personal account'
          end
        else
          "Team #{transaction.account.team.name}"
        end
      end

      def user_name
        if transaction.account.individual?
          'You'
        else
          transaction.owner&.first_name || transaction.card&.user&.first_name ||
            'You'
        end
      end

      def append_team_name?
        user.teams.active.count > 1
      end

      def body
        if transaction.refund?
          "#{user_name} got refunded #{cents_to_dollars_string(transaction.amount_in_cents)}#{append_team_name? ? " to #{team_name}" : ''}"
        elsif transaction.is_push_to_card?
          "#{user_name} deposited #{cents_to_dollars_string(transaction.amount_in_cents)}#{append_team_name? ? " to #{team_name}" : ''}"
        elsif transaction.amount_in_cents.negative? && transaction.card.present?
          "#{user_name} spent #{cents_to_dollars_string(transaction.amount_in_cents.abs)}#{append_team_name? ? " from #{team_name}" : ''}"
        else
          "#{cents_to_dollars_string(transaction.amount_in_cents, include_plus: true)}#{append_team_name? ? "\n(#{team_name})" : nil}"
        end
      end
    end
  end
end
