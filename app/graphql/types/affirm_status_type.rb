module Types
  class AffirmStatusType < BaseObject
    description 'BNPL status for a given user'

    class AffirmCtaType < BaseObject
      field :title, String, null: true
      field :action_url, String, null: true
    end

    field :opted_in_at, GraphQL::Types::ISO8601DateTime, null: true
    field :opted_out_at, GraphQL::Types::ISO8601DateTime, null: true
    field :state, String, null: true
    field :account_creation_url, String, null: true
    field :calls_to_action, [AffirmCtaType], null: true
  end
end
