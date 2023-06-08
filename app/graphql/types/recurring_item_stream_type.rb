module Types
  class RecurringItemStreamType < BaseObject
    description 'Recurring Item Streams detected against an account'

    field :id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :archived_at, GraphQL::Types::ISO8601DateTime, null: true
    field :average_amount_in_cents, Integer, null: true
    field :category, String, null: true
    def category
      @object.category.join(', ')
    end
    field :description, String, null: true
    field :first_date, GraphQL::Types::ISO8601Date, null: true
    field :flow, String, null: true
    field :frequency, String, null: true
    field :is_active, Boolean, null: true
    field :last_amount_in_cents, Integer, null: true
    field :last_date, GraphQL::Types::ISO8601Date, null: true
    field :merchant_name, String, null: true
    field :promoted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :source_type, String, null: true
    field :source_id, ID, null: true
    field :result, Types::Union::RecurringItemStreamResultType, null: true
  end
end
