module Mutations
  class CreateVirtualCard < BaseMutation
    description 'Issue a virtual card for a user to an account'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account to issue the card to'
    argument :idempotency_key, String, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(account_id:, idempotency_key: nil)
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

      if idempotency_key.present?
        begin
          IdempotencyKey.create(
            key: idempotency_key,
            location: self.class.name,
            user_id: current_user.id
          )
        rescue ActiveRecord::RecordNotUnique
          errors << {
            idempotency_key:
              'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
          }
        end
      end

      iiv =
        Cards::InstantIssueVirtual.new(
          account: account,
          user: current_user,
          auto_activate: true
        )
      card = iiv.process

      if card
        OpenStruct.new(card: card, errors: [])
      else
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
