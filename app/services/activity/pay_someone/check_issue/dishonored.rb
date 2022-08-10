module Activity
  module PaySomeone
    module CheckIssue
      class Dishonored < ::Activity::PaySomeone::Base
        include ApplicationHelper
        EVENT = 'check_payment_dishonored'

        def process
          return unless payment_type == 'check' && for_pay_someone?

          title = '⚠️  Alert: check was canceled'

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
          TransferMailer.refunded(transfer: payment, user: user).deliver
        end

        def account
          @account ||= payment.account
        end

        def body
          "The check you sent #{recipient} was canceled; funds have been deposited back into your account."
        end
      end
    end
  end
end
