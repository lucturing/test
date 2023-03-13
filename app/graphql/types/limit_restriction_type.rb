module Types
  class LimitRestrictionType < BaseObject
    field :id, ID, null: true, description: 'The record id'
    field :amount_in_cents, Integer, null: true
    field :limit_type, String, null: true
    field :limited_object_type, String, null: true
    field :limited_object_id, ID, null: true
    field :period, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :amount_updated_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'When the amount was last updated'
    field :last_synced_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'When the limit was last synced with banking network'
    field :admin_overrider, Types::AdminType, null: true
    field :revert_on, GraphQL::Types::ISO8601Date, null: true
  end
end
