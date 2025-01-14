module Mutations
  class EditCardPositions < BaseMutation
    description "Update the positions of a user's cards"

    argument :account_id, ID, required: true
    argument :card_positions,
             [Types::Input::CardPositionInputType],
             required: true

    field :cards, [Types::CardType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(account_id:, card_positions:)
      unless current_user
        return(
          OpenStruct.new(
            cards: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      positions =
        card_positions.map do |p|
          { id: p[:id].to_i, position: p[:position].to_i }
        end
      cards = current_user.cards.where(account_id:)
      ids_to_reposition = positions.map { |p| p[:id] }

      if (cards.pluck(:id) & ids_to_reposition).length !=
         ids_to_reposition.length
        return(
          OpenStruct.new(
            cards: nil,
            errors: [
              error_response(
                'id',
                'All cards must belong to the current user and account.'
              )
            ]
          )
        )
      end

      begin
        ActiveRecord::Base.transaction(requires_new: true) do
          cards.update_all(position: nil, updated_at: Time.current)
          cards.each do |card|
            card_position = positions.find { |p| p[:id] == card.id }
            card.update(position: card_position[:position])
          end
        end
      rescue ActiveRecord::RecordNotUnique => e
        return(
          OpenStruct.new(
            cards: nil,
            errors: [
              error_response('position', 'All positions must be unique.')
            ]
          )
        )
      end

      OpenStruct.new(cards:, errors: [])
    end
  end
end
