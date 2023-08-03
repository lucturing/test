module Mutations
  class EditCard < BaseMutation
    description 'Edit a card the current user owns'

    argument :id, ID, required: true
    argument :name, String, required: false
    argument :status,
             Types::Enum::CardStatusType,
             required: false,
             description: 'The status to update the card to.'
    argument :reason,
             Types::Enum::CardTerminationReasonType,
             required: false,
             description: 'The reason a card is being terminated'
    argument :pin,
             String,
             required: false,
             description:
               'The user-provided PIN code for the card - should be 4 digits'
    argument :issue_new_card,
             Boolean,
             required: false,
             description:
               'Whether a new card should be issued to replace the terminated one. Defaults to true'

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      name: nil,
      status: nil,
      reason: nil,
      pin: nil,
      issue_new_card: true
    )
      unless current_user
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      card = current_user.cards.find_by(id: id)

      unless card
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if card.bank_client == Vault::Client::TP_MISER_KEY
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'id',
                'That card cannot be edited this way. Please call the number on the back of the card.'
              )
            ]
          )
        )
      end

      if status && !status.in?(::Card::USER_EDITABLE_STATUS_CODES)
        return(
          OpenStruct.new(
            card: card,
            errors: [
              error_response(
                'status',
                "You can't change a card's status to #{status}"
              )
            ]
          )
        )
      end

      if status == ::Card::TERMINATED &&
           !reason.to_s.in?(::Card::TERMINATION_REASONS)
        return(
          OpenStruct.new(
            card: card,
            errors: [
              error_response(
                'status',
                "You can't cancel a card without a valid reason."
              )
            ]
          )
        )
      end

      card.update(name: name) if name.present?
      updater = ::Cards::Updater.new(card: card, user: current_user)

      updater.set_pin(pin: pin) if pin

      if status && card.status != status
        if status == ::Card::TERMINATED
          updater =
            Cards::Terminator.new(
              card: card,
              reason: reason,
              issue_new_card: issue_new_card
            )
          updater.process
        else
          updater.update_status(new_status: status)
        end
      end

      if updater.errors.present?
        return(
          OpenStruct.new(
            card: card.reload,
            errors:
              updater.errors.map do |err|
                error_response(err.keys[0].to_s, err.values[0])
              end
          )
        )
      else
        OpenStruct.new(card: card.reload, errors: [])
      end
    end
  end
end
