module Activity
  module CheckDeposits
    class DepositError < Activity::Base
      include ApplicationHelper
      EVENT = 'check_deposit_error'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        if user == deposit.creator
          title = 'Your check had an error'
          subtitle = 'There was an error with your check image.'
          event = EVENT
          grouping = 'check_deposit'
        else
          name = deposit.creator.first_name
          name_ownership = name.last == 's' ? "#{name}'" : "#{name}'s"
          title = "#{name_ownership} check had an error"
          subtitle = "There was an error with #{name_ownership} check image."
          event = EVENT
          grouping = 'messages'
        end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: subtitle,
            event: event,
            source: deposit,
            meta: meta.merge(grouping: grouping)
          )

        if user == deposit.creator
          title = 'Your check had an error'
          body =
            "There was an error with your $#{
              cents_to_dollars(deposit.amount_in_cents)
            } check image. Tap here to take another photo and resend."
          event = EVENT
          grouping = 'check_deposit'
        else
          name = deposit.creator.first_name
          name_ownership = name.last == 's' ? "#{name}'" : "#{name}'s"
          title = "#{name_ownership} check had an error"
          body =
            "There was an error with #{name_ownership} $#{
              cents_to_dollars(deposit.amount_in_cents)
            } check image. Tap here to message #{name}."
          event = EVENT
          grouping = 'messages'
        end
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: event,
          meta: meta.merge(grouping: grouping, alert_id: alert.id),
          no_rollup: true
        ).create
        CheckDepositMailer.error(check_deposit: deposit, user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end
