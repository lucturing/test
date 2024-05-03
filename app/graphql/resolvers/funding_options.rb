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
            astra_counterparties: [],
            goals: [],
            teams: Team.none,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account = current_user.accounts.open.find_by(id: account_id)

      # do not return paysomeone counterparties
      counterparties = current_user.counterparties.active.visible.transfer
      astra_counterparties =
        current_user.counterparties.active.visible.astra.where(
          astra_status: [
            Astra::Utils::ACTIVE_CARD_STATUS,
            Astra::Utils::FLAGGED_CARD_STATUS
          ]
        )

      goals =
        account.present? ? account.goals.active : current_user.goals.active

      accounts = current_user.accounts.open.to_a

      OpenStruct.new(
        accounts: accounts,
        counterparties: counterparties.to_a,
        astra_counterparties: astra_counterparties.to_a,
        goals: goals.to_a,
        teams: current_user.teams.active.order(:id).to_a,
        errors: []
      )
    end
  end
end
