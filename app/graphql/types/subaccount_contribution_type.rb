module Types
  class SubaccountContributionType < BaseObject
    description 'Contribution to a subaccount'

    field :name, String, null: true
    field :id, ID, null: true
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The suggested amount'
    field :owner, Types::UserType, null: true
    field :frequency, String, null: true
    field :contribution_type, String, null: true
    field :date, GraphQL::Types::ISO8601Date, null: true
  end
end
