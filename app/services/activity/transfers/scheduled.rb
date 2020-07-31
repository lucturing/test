module Activity
  module Transfers
    class Scheduled < Activity::Base
      include ApplicationHelper

      EVENT = 'new_scheduled_transfer'

      def transfer
        @transaction ||= Transfer.find(meta['id'])
      end

      def process
        if user.push_new_charges
          PushNotifications::Creator.new(
            user: user,
            title: "#{transfer.creator.first_name} setup a transfer.",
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
