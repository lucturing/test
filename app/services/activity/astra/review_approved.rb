module Activity
  module Astra
    class ReviewApproved < Activity::Base
      EVENT = 'astra_review_approved'.freeze

      def process
        return unless counterparty.present?

        PushNotifications::Creator.new(
          user: user,
          title: 'Your debit card is linked! 🎉',
          body:
            "Great news! Your #{counterparty.card_company} is now linked and ready for instant transfers.",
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
