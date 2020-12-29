module Activity
  module Transfers
    class Scheduled < Activity::Base
      include ApplicationHelper

      EVENT = 'new_scheduled_transfer'

      def transfer
        @transfer ||= Transfer.find(meta['id'])
      end

      def process
        return unless transfer && user.push_partner_alerts
        return unless user.id == transfer.creator_id
        return if transfer.book?

        adj = transfer.to_type == 'Counterparty' ? 'withdrawal' : 'deposit'
        title = "#{transfer.creator.first_name} setup a #{adj}"
        body =
          "#{transfer.creator.first_name} setup a #{
            transfer.frequency.humanize.downcase
          } #{cents_to_dollars_string transfer.amount_in_cents} #{adj} "
        body +=
          if transfer.to_type == 'Counterparty'
            "to #{transfer.to.plaid_institution_name || 'your bank'}."
          else
            "from #{transfer.from.plaid_institution_name || 'your bank'}."
          end

        body += ' Tap to view.'

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: meta.merge(grouping: 'transfers')
        ).create
      end

      def process_async
        process
      end
    end
  end
end
