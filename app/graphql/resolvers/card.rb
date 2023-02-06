module Resolvers
  class Card < BaseResolver
    type Types::CardType, null: true

    argument :id, ID, required: true

    def resolve(id:)
      return nil unless current_user
      current_user.cards.find_by(id: id)
    rescue ActiveRecord::RecordNotFound
      nil
    end
  end
end
