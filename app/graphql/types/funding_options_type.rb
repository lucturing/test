module Types
  class FundingOptionsType < BaseObject
    field :accounts, [Types::AccountType], null: true
    field :counterparties, [Types::CounterpartyType], null: true
    field :goals, [Types::GoalType], null: true
    field :errors, [Types::ErrorType], null: true
    field :teams, [Types::TeamType], null: true
  end
end
