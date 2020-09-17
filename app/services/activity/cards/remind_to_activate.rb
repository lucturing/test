module Activity
  module Cards
    class RemindToActivate < Activity::Base
      EVENT = 'card_awaiting_activation'

      def process
        PushNotifications::Creator.new(
          user: user,
          title: 'Activate your Zeta Card',
          body: "We're here to make your life easier",
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'overview')
        ).create
        true
      end

      def process_async
        process
      end
    end
  end
end
