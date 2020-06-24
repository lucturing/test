module Resolvers
  class CounterpartyPublicToken < BaseResolver
    argument :id, ID, required: true

    type String, null: true

    def resolve(id:)
      return nil unless current_user

      cp = current_user.counterparties.active.find_by(id: id)
      return nil unless cp
      token =
        PlaidApi::Auth.new.get_public_token(access_token: cp.plaid_access_token)
      return token
    end
  end
end
