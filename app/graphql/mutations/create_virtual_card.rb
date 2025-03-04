module Mutations
  class CreateVirtualCard < BaseMutation
    description 'Issue a virtual card for a user to an account'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account to issue the card to'
    argument :idempotency_key, String, required: false
    argument :template, Types::Enum::CardTemplateType, required: false
    argument :name, String, required: false
    argument :subaccount_id, ID, required: false
    argument :subaccount_type, String, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      account_id:,
      idempotency_key: nil,
      template: Card.templates[:standard],
      name: nil,
      subaccount_id: nil,
      subaccount_type: 'Goal'
    )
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

      subaccount = subaccount_id.present? ? account.subaccounts.active.find_by(id: subaccount_id) : nil
      if subaccount_id && subaccount.nil?
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'subaccount_id',
                "Could not issue a card for that #{subaccount_type}."
              )
            ]
          )
        )
      end

      cards_plus_issuance_checker =
        Cards::CardsPlusIssuanceChecker.new(
          user: current_user,
          account:
        )
      unless cards_plus_issuance_checker.allowed?
        return(
          OpenStruct.new(
            card: nil,
            errors:
              cards_plus_issuance_checker.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end

      issuer =
        Cards::VirtualIssuer.new(
          account:,
          user: current_user,
          template:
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
          errors << {
            idempotency_key:
              'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
          }
        end
      end

      issuer.process
      card = issuer.card
      if card
        card.update(name:) if name.present?

        if subaccount.present?
          Rules::CardCreator.new(
            card:,
            user: current_user,
            subaccount:
          ).create
        end

        OpenStruct.new(card: card.reload, errors: [])
      else
        OpenStruct.new(
          card: nil,
          errors: issuer.errors.map { |k, v| error_response(k, v) }
        )
      end
    end
  end
end
