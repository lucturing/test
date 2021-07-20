module Resolvers
  module Admin
    class Cards < BaseResolver
      type [Types::CardType], null: true

      argument :user_id, ID, required: true

      def resolve(user_id:)
        return nil unless current_admin

        Card.where(user_id: user_id)
      end
    end
  end
end
