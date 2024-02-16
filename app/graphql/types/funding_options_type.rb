module Types
  class FundingOptionsType < BaseObject
    field :accounts,
          [Types::AccountType],
          null: true,
          description:
            '[Deprecated - please use teams] Accounts the user has access to'
    field :counterparties,
          [Types::CounterpartyType],
          null: true,
          description: 'Counterparties the user has access to'
    field :astra_counterparties,
          [Types::CounterpartyType],
          null: true,
          description: 'Astra Counterparties the user has access to'
    field :goals,
          [Types::GoalType],
          null: true,
          description:
            '[Deprecated - please use teams] Goals the user has access to'
    field :errors, [Types::ErrorType], null: true
    field :teams,
          [Types::TeamType],
          null: true,
          description:
            'Teams the current user is in. Use this to drilldown to accounts, subaccounts and counterparties'
  end
end
