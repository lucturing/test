module Activity
  module Transfers
    class Scheduled < Activity::Base
      include ApplicationHelper

      EVENT = 'new_scheduled_transfer'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer && user.push_partner_alerts

        # Pay Someone transfers have their own alerts
        return if transfer.context == ::PaySomeone::Query::CONTEXT

        return if user.id == transfer.creator_id || transfer.internal_book?
        adj = transfer.to_type == 'Counterparty' ? 'withdrawal' : 'deposit'
        title = "#{transfer.creator.first_name} set up a #{adj}"
        body =
          "#{transfer.creator.first_name} setup a #{
            transfer.frequency.humanize.downcase
          } #{cents_to_dollars_string transfer.amount_in_cents} #{adj} "
        body += transfer_name_and_direction

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: 'Tap for more details.',
          event: EVENT,
          meta:
            meta.merge(
              alert_id: alert.id,
              grouping: 'transfers',
              team_id: transfer.account.team&.id
            )
        ).create
      end

      def transfer_name_and_direction
        if transfer.to_type == 'Counterparty'
          "to #{transfer.to.plaid_institution_name || 'your bank'}."
        elsif transfer.from_type == 'Counterparty'
          "from #{transfer.from.plaid_institution_name || 'your bank'}."
        else
          "to #{transfer.to.name}."
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
