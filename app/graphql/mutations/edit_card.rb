module Mutations
  class EditCard < BaseMutation
    description "Edit a card the current user owns"

    argument :id, ID, required: true
    argument :status, String, required: true
    argument :reason, String, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, status:, reason: nil)
      card = Card.find_by(
        account_id: current_user.accounts.pluck(:id),
        id: id
      )

      return OpenStruct.new(
        card: nil,
        errors: [error_response('id', 'could not be found')]
      ) unless card

      if status == 'frozen'
        card.freeze!
      elsif status == 'active' && card.status == 'frozen'
        card.unfreeze!
      elsif status == 'active'
        card.activate!
      elsif status == 'replace'
        return OpenStruct.new(
          card: nil,
          errors: [error]
        ) unless reason.present? && reason.in?(['damaged', 'lost', 'stolen'])
        card.replace!(reason: reason)
      end

      OpenStruct.new(
        card: card,
        errors: []
      )
    end
  end
end
