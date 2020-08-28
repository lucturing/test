module Activity
  module Transfers
    class Scheduled < Activity::Base
      include ApplicationHelper

      EVENT = 'new_scheduled_transfer'

      def transfer
        @transfer ||= Transfer.find(meta['id'])
      end

      def process
        if user.push_new_charges
          title =
            if transfer.book?
              "#{transfer.creator.first_name} transferred $#{
                cents_to_dollars transfer.amount_in_cents
              } to #{
                if transfer.to.is_a?(Account)
                  'available to spend'
                else
                  transfer.to.is_a?(Goal) ? transfer.to.nickname : ''
                end
              }"
            else
              "#{transfer.creator.first_name} setup a transfer."
            end
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: 'Tap to view',
            event: EVENT,
            meta: meta.merge(grouping: 'transfers')
          ).create
        end
      end

      def process_async
        process
      end
    end
  end
end
