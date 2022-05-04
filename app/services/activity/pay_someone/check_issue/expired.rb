module Activity
  module PaySomeone
    module CheckIssue
      class Expired < ::Activity::PaySomeone::Base
        include ApplicationHelper
        EVENT = 'check_payment_expired'

        def process
          return unless payment_type == 'check' && for_pay_someone?
          return if previously_alerted?

          title = '⚠️  Alert: check expired'
          alert_body =
            "The check you sent #{recipient} expired; funds have been deposited back into your account."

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
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: alert_body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'transfers',
                alert_id: alert.id,
                team_id: payment&.account&.team&.id
              ),
            no_rollup: true,
            priority: 'high'
          ).create
          TransferMailer.refunded(transfer: payment, user: user).deliver
        end

        private

        def previously_alerted?
          Alert
            .where(user: user, event: EVENT)
            .where("meta->>'id' = ?", payment.id.to_s)
            .exists?
        end
      end
    end
  end
end
