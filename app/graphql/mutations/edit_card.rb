module Mutations
  class EditCard < BaseMutation
    description "Edit a card the current user owns"

    argument :id, ID, required: true
    argument :status, String, required: true

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, status:)
      card = Card.find_by(
        account_id: current_user.accounts.pluck(:id),
        id: id
      )

      return OpenStruct.new(
        card: nil,
        errors: [error_response('id', 'could not be found')]
      ) unless card

      OpenStruct.new(
        card: card,
        errors: nil
      )
    end
  end
end