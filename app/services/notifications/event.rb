module Notifications
  class Event
    # event names
    COMMENT_CREATED = 'comment.created'
    POSSIBLE_TRAN_MODIFIED = 'possible_tran.upserted'

    class << self
      def instrument(event_name, **payload)
        ActiveSupport::Notifications.instrument(event_name, payload)
      end

      def subscribe(event_name, &block)
        ActiveSupport::Notifications.subscribe(
          event_name
        ) do |name, start, finish, id, payload|
          # can perform logging or any alerting/instrumentation here
          block.call(payload)
        end
      end

      def unsubscribe(event_name_or_subscriber)
        ActiveSupport::Notifications.unsubscribe event_name_or_subscriber
      end
    end
  end
end
