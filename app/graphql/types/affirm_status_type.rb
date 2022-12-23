module Types
  class AffirmStatusType < BaseObject
    description 'BNPL status for a given user'

    class AffirmCtaType < BaseObject
      field :title, String, null: true
      field :action_url, String, null: true
    end

    class AffirmCardType < BaseObject
      field :utc_expiry, GraphQL::Types::ISO8601DateTime, null: true
      field :amount, Integer, null: true
    end

    field :opted_in_at, GraphQL::Types::ISO8601DateTime, null: true
    field :opted_out_at, GraphQL::Types::ISO8601DateTime, null: true
    field :state, String, null: true
    field :account_creation_url, String, null: true
    field :prequalified_amount, Integer, null: true
    field :active_card, AffirmCardType, null: true
    field :calls_to_action, [AffirmCtaType], null: true
  end
end
