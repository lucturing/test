module Notifications
  class BaseSubscription
    class << self
      def active_subscribers
        @active_subscribers ||= {}
      end

      def subscriptions
        @subscriptions ||= {}
      end

      def subscribe(to:, &block)
        subscriptions[to] = block
      end

      def init
        # Remove any existing subscriptions on initialization
        active_subscribers.each do |name, subscriber|
          Notifications::Event.unsubscribe(subscriber)
        end

        @active_subscribers =
          subscriptions.each_with_object({}) do |(name, block), hash|
            hash[name] =
              Notifications::Event.subscribe(name) do |payload|
                block.call(payload)
              end
          end
      end
    end
  end
end
