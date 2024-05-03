module Activity
  module Astra
    class ReviewRejected < Activity::Base
      EVENT = 'astra_review_rejected'.freeze

      def process
        return unless counterparty.present?

        PushNotifications::Creator.new(
          user: user,
          title: 'Debit card linking issue 😕',
          body:
            'We had trouble linking your debit card for instant transfers. Please check your card details and try again.',
          meta: meta.merge(grouping: 'transfers'),
          event: EVENT,
          priority: 'high',
          no_rollup: true
        ).create
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end

      private

      def counterparty
        @counterparty ||= user.counterparties.find_by(id: meta['id'])
      end
    end
  end
end
