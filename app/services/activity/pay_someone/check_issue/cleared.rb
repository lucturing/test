module Activity
  module PaySomeone
    module CheckIssue
      class Cleared < ::Activity::PaySomeone::Base
        include ApplicationHelper
        EVENT = 'check_payment_cashed'

        def process
          return unless payment_type == 'check' && for_pay_someone?

          title = 'Check cashed!'
          alert_body = "Your check payment to #{recipient} was cashed."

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
          TransferMailer.cashed(transfer: payment, user: user).deliver
        end
      end
    end
  end
end
