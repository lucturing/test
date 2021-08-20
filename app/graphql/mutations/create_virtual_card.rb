module Mutations
  class CreateVirtualCard < BaseMutation
    description 'Issue a virtual card for a user to an account'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account to issue the card to'

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(account_id:)
      unless current_user
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account = current_user.accounts.find_by(id: id)

      unless account
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('account_id', 'could not be found')]
          )
        )
      end

      unless account.has_ability?(:virtual_cards)
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response('account_id', 'Is not eligible for virtual cards')
            ]
          )
        )
      end
      iss_rec =
        Cards::IssuanceRecorder.new(
          user: current_user,
          account: account,
          card_product: CardProduct.virtual_fbo_card_product,
          skip_auto_enqueue: true
        )
      cir = iss_rec.issue_new_card

      unless cir && cir.persisted?
        errors =
          if iss_rec.errors
            iss_rec.errors.map do |err|
              error_response(err.keys[0].to_s, err.values[0])
            end
          else
            error_response(
              'account_id',
              'Could not issue a virtual card. Please contact your concierge.'
            )
          end
        return OpenStruct.new(card: nil, errors: errors)
      end

      issuer = Cards::Issuer.new(card_issue_record: cir)
      issuer.issue
      existing_virtual_card_ids = account.cards.virtual.pluck(:id)

      # if it was a good sync issuing, return the card
      return OpenStruct.new(card: issuer.card, errors: []) if issuer.card

      # if the issuing returned a 202 for whatever reason, the issuer will
      # sync cards, so we need to know if / which was the new one added
      new_card_id =
        if updater.errors.present?

        else
          OpenStruct.new(card: card.reload, errors: [])
        end
    end
  end
end
