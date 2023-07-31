module Mutations
  class IssueCard < BaseMutation
    self::Error = Class.new(StandardError)

    description 'Issue a card for this user and specified account'

    argument :account_id, ID, required: true
    argument :modality, Types::Enum::CardModalityType, required: false
    argument :idempotency_key, String, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    attr_reader :account_id, :modality

    def resolve(
      account_id:,
      modality: CardProduct::PHYSICAL_KEY,
      idempotency_key: nil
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

      if account.cards.send(modality.to_sym).not_canceled.present?
        return(
          OpenStruct.new(
            card: nil,
            errors: [
              error_response(
                'account_id',
                'This account has already issued cards.'
              )
            ]
          )
        )
      end

      account_issuer =
        Accounts::IssueCards.new(account: account, modality: modality)
      account_issuer.process

      if account_issuer.errors.present?
        OpenStruct.new(
          card: nil,
          errors: [error_response('account_id', account_issuer.errors.first)]
        )
      else
        OpenStruct.new(
          card:
            account_issuer
              .cards
              .select { |c| c.user_id == current_user.id }
              .first,
          errors: []
        )
      end
    end
  end
end
