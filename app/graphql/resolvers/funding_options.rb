module Resolvers
  class FundingOptions < BaseResolver
    type Types::FundingOptionsType, null: true

    argument :account_id,
             ID,
             required: false,
             description:
               '[Deprecated] Counterparties can be used across accounts'

    def resolve(account_id: nil)
      unless current_user
        return(
          OpenStruct.new(
            accounts: [],
            counterparties: [],
            goals: [],
            teams: Team.none,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account = current_user.accounts.find_by(id: account_id)

      # do not return paysomeone counterparties
      counterparties = current_user.counterparties.active.visible.transfer

      goals =
        account.present? ? account.goals.active : current_user.goals.active

      accounts =
        if !current_user.fbo_pending_migration
          current_user.accounts.to_a
        elsif current_user.fbo_pending_migration.fully_complete?
          current_user.accounts.to_a
        else
          current_user.accounts.to_a
        end

      OpenStruct.new(
        accounts: accounts,
        counterparties: counterparties.to_a,
        goals: goals.to_a,
        teams: current_user.teams.order(:id).to_a,
        errors: []
      )
    end
  end
end
