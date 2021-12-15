module Activity
  module PaySomeone
    module CheckIssue
      class Dishonored < ::Activity::PaySomeone::Base
        include ApplicationHelper
        EVENT = 'check_payment_dishonored'

        def process
          return unless payment_type == 'check' && for_pay_someone?

          title = '⚠️  Alert: check was canceled'
          alert_body =
            "The check you sent #{recipient} was canceled; funds have been deposited back into your account."

          alert =
            Alert.create(
              user: user,
              title: title,
              subtitle: alert_body,
              event: EVENT,
              source: payment,
              meta: meta.merge(grouping: 'move_money'),
              team: payment.account.team
            )
          TransferMailer.refunded(transfer: payment, user: user).deliver
        end
      end
    end
  end
end
