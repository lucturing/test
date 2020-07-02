module Resolvers
  class FundingOptions < BaseResolver
    type Types::FundingOptionsType, null: true

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            accounts: [],
            counterparties: [],
            goals: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      OpenStruct.new(
        accounts: current_user.accounts,
        counterparties: current_user.counterparties.active,
        goals: current_user.goals.active,
        errors: []
      )
    end
  end
end
