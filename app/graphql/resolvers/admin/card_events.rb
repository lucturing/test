module Resolvers
  module Admin
    class CardEvents < BaseResolver
      PER_PAGE = 30
      argument :card_id, ID, required: false
      argument :user_id, ID, required: false
      argument :page, Integer, required: false

      type Types::AdminCardEventsPaginationType, null: true

      def resolve(user_id: nil, card_id: nil, page: 1)
        unless current_admin
          return OpenStruct.new(card_events: CardEvent.none, page_count: 0)
        end

        card = ::Card.find_by(id: card_id)
        user = ::User.find_by(id: user_id)

        unless card.present? || user.present?
          return OpenStruct.new(card_events: CardEvent.none, page_count: 0)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::CardEvents',
          params: {
            card_id:,
            user_id:,
            page:
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        card_events = if card.present?
                        card.card_events
                      elsif user.present?
                        user.card_events
                      end

        OpenStruct.new(
          card_events: card_events
              .order(created_at: :desc)
              .paginate(page: page || 1, per_page: PER_PAGE),
          page_count: (card_events.count.to_f / PER_PAGE).ceil,
          total_card_events: card_events.count
        )
      end
    end
  end
end
