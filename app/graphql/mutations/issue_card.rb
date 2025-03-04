module Mutations
  class IssueCard < BaseMutation
    self::Error = Class.new(StandardError)

    description 'Issue a card for this user and specified account'

    argument :account_id, ID, required: true
    argument :modality, Types::Enum::CardModalityType, required: false
    argument :skip_issuable_check,
             Boolean,
             required: false,
             description: <<~DESC.squish
               Skip the check to see if the account has had cards issued already.
               Will not issue additional cards if this is set to true, but will not
               raise an error (instead, will return the existing card)
             DESC
    argument :idempotency_key, String, required: false
    argument :name, String, required: false
    argument :subaccount_id, ID, required: false
    argument :subaccount_type, String, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    attr_reader :account_id, :modality

    def resolve(
      account_id:,
      modality: CardProduct::PHYSICAL_KEY,
      idempotency_key: nil,
      skip_issuable_check: false,
      name: nil,
      subaccount_id: nil,
      subaccount_type: 'Goal'
    )
      unless current_user.present?
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      account = current_user.accounts.find_by(id: account_id)

      if account.blank?
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'account_id',
                'Could not issue a card at this time. Please contact your Concierge for assistance.'
              )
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

      account_issuer =
        Accounts::IssueCards.new(
          account:,
          modality:,
          initiating_user: current_user,
          skip_issuable_check:
        )
      account_issuer.process

      if account_issuer.errors.present?
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('account_id', account_issuer.errors.first)]
          )
        )
      end

      unless current_user.reload.cards.not_canceled.exists?(
        account:,
        modality:
      )
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'account_id',
                'Could not issue a card at this time. Please contact your Concierge for assistance.'
              )
            ]
          )
        )
      end

      card = account_issuer.cards.select do |c|
        c.user_id == current_user.id
      end.first || current_user.cards.not_canceled.where(
        account:, modality:
      ).last

      if card
        card.update(name:) if name.present?

        if subaccount.present?
          Rules::CardCreator.new(card:,
                                 user: current_user,
                                 subaccount:).create
        end
      end

      OpenStruct.new(
        card:,
        errors: []
      )
    end
  end
end
