module Types
  class LimitRestrictionType < BaseObject
    field :id, ID, null: true, description: 'The record id'

    field :amount_in_cents, Integer, null: true
    field :creator_id, ID, null: true
    field :creator_notes, String, null: true
    field :creator_type, String, null: true

    field :limit_type, String, null: true
    field :limit_object_type, String, null: true
    field :limited_object_id, ID, null: true
    field :period, String, null: true

    field :activate_at, GraphQL::Types::ISO8601DateTime, null: true
    field :activated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :deactivate_at, GraphQL::Types::ISO8601DateTime, null: true
    field :decactivated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end
