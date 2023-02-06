module Resolvers
  module Admin
    class CardEvents < BaseResolver
      PER_PAGE = 30
      argument :card_id, ID, required: true
      argument :page, Integer, required: false

      type Types::AdminCardEventsPaginationType, null: true

      def resolve(card_id:, page: 1)
        unless current_admin
          return OpenStruct.new(card_events: CardEvent.none, page_count: 0)
        end

        card = ::Card.find_by(id: card_id)

        unless card
          return OpenStruct.new(card_events: CardEvent.none, page_count: 0)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::CardEvents',
          params: {
            card_id: card_id,
            page: page
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        OpenStruct.new(
          card_events:
            card
              .card_events
              .order(created_at: :desc)
              .paginate(page: page || 1, per_page: PER_PAGE),
          page_count: (card.card_events.count.to_f / PER_PAGE).ceil,
          total_card_events: card.card_events.count
        )
      end
    end
  end
end
