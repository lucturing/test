module Activity
  module Transactions
    class InterestPayout < Activity::Base
      include ApplicationHelper

      EVENT = 'interest_payout'

      def transaction
        @transaction ||= Tran.find(meta['id'])
      end

      def ia
        @ia ||= transaction.transfer&.source
      end

      def process
        unless transaction && ia.is_a?(InternalAdjustment) &&
               ia.code == 'interest_disbursement' &&
               transaction.archived_at.nil?
          return
        end

        alert =
          Alert.create(
            user:,
            title:,
            subtitle: body,
            source: transaction,
            event: EVENT,
            meta: meta.merge(grouping: 'transaction'),
            team: transaction.account&.team
          )

        return unless team.push_updates_to?(user:, type: :push_new_charges)

        PushNotifications::Creator.new(
          user:,
          title:,
          body:,
          event: 'new_transaction',
          meta:
            meta.merge(
              grouping: 'transaction',
              team_id: team&.id,
              alert_id: alert.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end

      def team
        @team ||= transaction.account.team
      end

      def body
        if ia.subcode == 'vip'
          snapshot =
            transaction.account.monthly_account_snapshots.find_by(
              month: (transaction.occurred_at - 1.month).month,
              year: (transaction.occurred_at - 1.month).year
            )
          base =
            "Woohoo! Your status earned you #{snapshot&.interest_rate ? snapshot.interest_as_apy : Account.current_vip_apy}% APY interest last month"
          if transaction.account.individual?
            "#{base} to your personal account.\n#{cents_to_dollars_string(
              transaction.amount_in_cents, include_plus: true
            )}"
          else
            "#{base} on Team #{transaction.account.team.name}'s account.\n#{cents_to_dollars_string(
              transaction.amount_in_cents, include_plus: true
            )}"
          end
        else
          <<~EOF.chomp
            #{cents_to_dollars_string(transaction.amount_in_cents, include_plus: true)}
            #{transaction.display_date.strftime('%b %d')}
          EOF
        end
      end

      def title
        if ia.subcode == 'vip'
          'Zeta VIP Savings Boost 🚀'
        elsif transaction.account.joint?
          "Team #{transaction.account.team.name} Zeta Boost"
        elsif transaction.account.individual?
          'Zeta Boost'
        end
      end
    end
  end
end
