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

      account = current_user.accounts.find_by(id: account_id)

      unless account
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response('account_id', 'That account could not be found')
            ]
          )
        )
      end

      unless account.enabled_feature?(:virtual_cards)
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'account_id',
                'This account is not eligible for virtual cards'
              )
            ]
          )
        )
      end
      iiv =
        Cards::InstantIssueVirtual.new(
          account: account,
          user: current_user,
          auto_activate: true
        )
      card = iiv.process

      return OpenStruct.new(card: card, errors: []) if card

      if iiv.errors.present?
        OpenStruct.new(
          card: nil,
          errors:
            error_response(
              'account_id',
              'Could not issue a virtual card. Please contact your concierge.'
            )
        )
      end
    end
  end
end
