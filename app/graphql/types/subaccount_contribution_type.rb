module Types
  class SubaccountContributionType < BaseObject
    description 'Contribution to a subaccount'
    class ContributionInstanceType < BaseObject
      field :id, ID, null: true
      field :type, String, null: true
    end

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
    field :next_instance, ContributionInstanceType, null: true
  end
end
