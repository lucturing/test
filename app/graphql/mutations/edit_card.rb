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
    argument :limit_amount_in_cents,
             Integer,
             required: false,
             description: 'The user-provided amount limit to apply to the card'

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      name: nil,
      status: nil,
      reason: nil,
      pin: nil,
      issue_new_card: true,
      limit_amount_in_cents: nil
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

      if limit_amount_in_cents && limit_amount_in_cents < 0
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'limit_amount_in_cents',
                'Must be a positive number'
              )
            ]
          )
        )
      end

      if limit_amount_in_cents && !can_edit_limits?
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'limit_amount_in_cents',
                "Sorry, you can't edit your card limits at this time."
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

      # Limit Handling
      if limit_amount_in_cents
        updater =
          Limits::RestrictionUpdater.new(
            limit_restriction: card.limit_restrictions.first,
            amount_in_cents: limit_amount_in_cents,
            notes:
              "User #{current_user.id} modified card limit to #{limit_amount_in_cents}",
            creator: current_user,
            process_on: Date.current
          )
        updater.process
        if updater.errors.present?
          return(
            OpenStruct.new(
              card: card.reload,
              errors:
                updater.errors.map do |e|
                  error_response(
                    if e[:field] == 'amount_in_cents'
                      'limitAmountInCents'
                    else
                      e[:field]
                    end,
                    e[:error]
                  )
                end
            )
          )
        end
      end

      updater = ::Cards::Updater.new(card: card, user: current_user)

      # Pin Handling
      updater.set_pin(pin: pin) if pin

      # Status Handling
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
      end

      OpenStruct.new(card: card.reload, errors: [])
    end

    def can_edit_limits?
      # Flag to enable/disable card limit editing for Zeta+ subscribers (otherwise only
      # internal team members can edit limits)
      if ENV.fetch('ENABLE_CARD_LIMIT_EDIT', 'false') == 'true'
        current_user.zeta_plus_subscriber?
      else
        current_user.team_member?
      end
    end
  end
end
