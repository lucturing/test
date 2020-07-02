module Types
  class OverviewComingUpType < BaseObject
    field :transfers, [Types::TransferType], null: true
    field :errors, [Types::ErrorType], null: true
  end
end
