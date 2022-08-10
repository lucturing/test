module Activity
  module PaySomeone
    module CheckIssue
      class Cleared < ::Activity::PaySomeone::Base
        include ApplicationHelper
        EVENT = 'check_payment_cashed'

        def process
          return unless payment_type == 'check' && for_pay_someone?

          title = "#{recipient} received your payment"

          alert =
            Alert.create(
              user: user,
              title: title,
              subtitle: body,
              event: EVENT,
              source: payment,
              meta: meta.merge(grouping: 'move_money'),
              team: payment.account.team
            )
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'move_money',
                alert_id: alert.id,
                team_id: payment&.account&.team&.id
              ),
            no_rollup: true,
            priority: 'high'
          ).create
          TransferMailer.cashed(transfer: payment, user: user).deliver
        end

        def account
          @account ||= payment.account
        end

        def body
          if account.joint?
            "Your check payment from Team #{possessive(account.team&.name)} account to #{recipient} was cashed."
          elsif account.individual?
            "The check payment from your personal account to #{recipient} was cashed."
          end
        end
      end
    end
  end
end
