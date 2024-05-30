module Mutations
  class CreatePhysicalCard < BaseMutation
    description 'Issue a physical card for a user to an account, charging a fee if applicable'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account to issue the card to'
    argument :companion_id,
             ID,
             required: false,
             description: 'The ID of the companion to issue the card to'
    argument :idempotency_key, String, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(account_id:, idempotency_key: nil, companion_id: nil)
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

      companion =
        if companion_id.present?
          account.companions.active.find_by(id: companion_id)
        else
          nil
        end

      if companion_id && companion.blank?
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'companion_id',
                'That companion could not be found'
              )
            ]
          )
        )
      end

      issuer =
        Cards::PhysicalIssuer.new(
          account: account,
          user: current_user,
          companion: companion
        )
      unless issuer.validator.allowed?
        return(
          OpenStruct.new(
            card: nil,
            errors:
              issuer
                .validator
                .errors
                .map { |e| error_response(e.keys.first, e.values.first) }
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
          return(
            OpenStruct.new(
              card: nil,
              errors:
                issuer.errors.map do |hash|
                  error_response(
                    'idempotency_key',
                    'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
                  )
                end
            )
          )
        end
      end

      issuer.process

      if issuer.card
        if companion.present?
          account.owners.each do |owner|
            ActivityEvent.create(
              user: owner,
              event: Activity::Companions::CardIssued::EVENT,
              meta: {
                account_id: account.id,
                companion_id: companion.id
              }
            )
          end
        end
        OpenStruct.new(card: issuer.card, errors: [])
      else
        OpenStruct.new(
          card: nil,
          errors:
            issuer.errors.map do |hash|
              error_response(hash.keys.first, hash.values.first)
            end
        )
      end
    end
  end
end
