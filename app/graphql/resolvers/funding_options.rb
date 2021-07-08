module Resolvers
  class FundingOptions < BaseResolver
    type Types::FundingOptionsType, null: true

    argument :account_id, ID, required: false

    def resolve(account_id: nil)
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

      account = current_user.accounts.find_by(id: account_id)
      counterparties =
        if account.present?
          current_user.counterparties.active.where(account_id: account.id)
        else
          current_user.counterparties.active
        end

      goals =
        account.present? ? account.goals.active : current_user.goals.active

      OpenStruct.new(
        accounts: current_user.accounts,
        counterparties: counterparties,
        goals: goals,
        errors: []
      )
    end
  end
end
