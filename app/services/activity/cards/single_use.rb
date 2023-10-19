module Activity
  module Cards
    class SingleUse < Activity::Base
      # Emitted when a single-use card is terminated after a qualifying card event.
      EVENT = 'card_single_use'.freeze

      def process
        return unless card.present?
        return if already_notified?

        body = <<~MSG.chomp
        Your single use card #{card.name.presence || "ending in #{card.last_four}"} was terminated.
        (Team #{team.name})
        MSG

        PushNotifications::Creator.new(
          user: user,
          title: vendor_name,
          body: body,
          meta: meta.merge(grouping: 'virtual_cards', team_id: team&.id),
          event: EVENT,
          priority: 'high',
          no_rollup: true
        ).create
      end

      def process_async
        process
      end

      private

      def card
        @card ||= user.cards.find_by(id: meta['id'])
      end

      def team
        card.account&.team
      end

      def vendor_name
        # Grab the first merchant name from the card events, or the first
        # tx name if the card event doesn't have a matched merchant yet
        card
          .card_events
          .order(created_at: :asc)
          .map { |ce| ce.merchant&.name }
          .compact
          .first ||
          card.trans.order(created_at: :asc).pluck(:name).compact.first
      end

      def already_notified?
        user
          .activity_events
          .where.not(id: id)
          .where("meta->>'id' = ?", meta['id'].to_s)
          .where(event: EVENT)
          .exists?
      end
    end
  end
end
