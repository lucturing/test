module Activity
  module CheckDeposits
    class ReturnedError < Activity::Base
      include ApplicationHelper
      EVENT = 'check_deposit_returned'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        if user == deposit.creator
          title = 'Your check was returned'
          subtitle =
            'The check you deposited was returned by the issuing bank. Tap for more details.'
          event = EVENT
          grouping = 'check_deposit'
        else
          name = deposit.creator.first_name
          name_ownership = name.last == 's' ? "#{name}'" : "#{name}'s"
          title = "#{name_ownership} check was returned"
          subtitle =
            "The check #{
              name
            } deposited was returned by the issuing bank. Tap here to message #{
              name
            }."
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
          title = 'Your check was returned'
          body =
            "Your $#{
              cents_to_dollars(deposit.amount_in_cents)
            } check was returned by the issuing bank. Tap for more details."
          event = EVENT
          grouping = 'check_deposit'
        else
          name = deposit.creator.first_name
          name_ownership = name.last == 's' ? "#{name}'" : "#{name}'s"
          title = "#{name_ownership} check was returned"
          body =
            "#{name_ownership} $#{
              cents_to_dollars(deposit.amount_in_cents)
            } check was returned. Tap here to message #{name}."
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

        CheckDepositMailer.returned(check_deposit: deposit, user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end
