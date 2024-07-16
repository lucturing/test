module Mutations
  class UpdateDigitalWalletToken < BaseMutation
    description 'Remove a digital wallet token for a given card'

    argument :id, ID, required: true
    argument :status, Types::Enum::DigitalWalletTokenStatusType, required: true

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      status:
    )
      unless current_user
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      dwt = DigitalWalletToken.find_by(id:)
      card = dwt&.card
      if dwt.blank? || card.blank? || !card.editable_by_user?(current_user)
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      updater = ::DigitalWallet::StatusUpdater.new(
        digital_wallet_token: dwt,
        new_status: status
      )
      if updater.process
        OpenStruct.new(card: card.reload, errors: [])
      else
        OpenStruct.new(card: card.reload, errors: updater.errors)
      end
    end
  end
end
