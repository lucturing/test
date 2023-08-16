module Activity
  module Transfers
    class Scheduled < Activity::Base
      include ApplicationHelper

      EVENT = 'new_scheduled_transfer'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        unless transfer &&
                 team.push_updates_to?(user: user, type: :push_partner_alerts)
          return
        end

        # Pay Someone transfers have their own alerts
        if transfer.context == ::PaySomeone::Query::CONTEXT ||
             transfer.context == ::PaySomeone::Query::ZETA_PAY_CONTEXT
          return
        end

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
            team: team
          )

        # Do not send push notifications for book transfers from automations
        skip_push_notif =
          transfer.external_book? && transfer.source&.is_a?(AutomationInstance)

        unless skip_push_notif
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: 'Tap for more details.',
            event: EVENT,
            meta:
              meta.merge(
                alert_id: alert.id,
                grouping: 'transfers',
                team_id: team&.id
              )
          ).create
        end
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

      private

      def team
        @team ||= transfer.account.team
      end
    end
  end
end
