module Types
  class InternalAdjustmentType < BaseObject
    implements Types::Interface::Model
    field :amount_in_cents, Integer, null: true
    field :code, String, null: true
    field :creator_type, String, null: true
    field :creator_id, ID, null: true
    field :from, Types::Union::TransferrableSource, null: true
    field :from_type, String, null: true
    field :to, Types::Union::TransferrableSource, null: true
    field :to_type, String, null: true
    field :status, String, null: true
    field :reason, String, null: true
    field :error_message, String, null: true
    field :processing_initiated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :processing_completed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :source, Types::Union::InternalAdjustmentSource, null: true
    field :source_type, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true

    field :transfers, [Types::TransferType], null: true
  end
end
