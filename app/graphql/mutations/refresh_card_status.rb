module Mutations
  class RefreshCardStatus < BaseMutation
    description "Refresh the statuses of the current users cards."

    field :cards, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve
      return OpenStruct.new(
        card: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      current_user.accounts.map do |account|
        Galileo::Cards.new(account: account).update_cards
        account.update(status: 'active')
      end

      OpenStruct.new(
        card: current_user.accounts.map(&:cards).flatten,
        errors: nil
      )
    end
  end
end