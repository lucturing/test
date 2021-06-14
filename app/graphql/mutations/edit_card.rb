module Mutations
  class EditCard < BaseMutation
    description 'Edit a card the current user owns'

    argument :id, ID, required: true
    argument :status, Types::Enum::CardStatusType, required: false
    argument :reason, String, required: false
    argument :pin, Integer, required: false
    argument :issue_new_card, Boolean, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, status: nil, reason: nil, pin: nil, issue_new_card: false)
      current_user.cards.find_by(id: id)

      unless card
        return(
          OpenStruct.new(
            card: nil, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if status && !status.in?(Card::USER_EDITABLE_STATUS_CODES)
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

      if status == 'terminated' && !reason.to_s.in?(Card::TERMINATION_REASONS)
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

      updater = Cards::Updater.new(card: card, user: current_user)
      if status && status != 'terminated'
        updater.update_status(new_status: status)
      elsif status && status == 'terminated'
        updater.terminate(reason: reason, issue_new_card: issue_new_card)
      elsif pin.present?
        updater.set_pin(pin: pin)
      end

      if updater.errors.present?
        return(
          OpenStruct.new(
            check_deposit: nil,
            errors: updater.errors.map { |k, v| error_response(k.to_s, v) }
          )
        )
      else
        OpenStruct.new(card: card, errors: [])
      end
    end
  end
end
