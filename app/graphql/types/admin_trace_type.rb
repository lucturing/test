module Types
  class AdminTraceType < ::Types::BaseObject
    field :trace_id, String, null: true
    field :atm_network_fee_in_cents, Integer, null: true
    field :atm_transaction, Boolean, null: true
    field :decline, Boolean, null: true
    field :foreign_transaction, Boolean, null: true
    field :fee_processed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :fee_exempt, Boolean, null: true, method: :fee_exempt?
  end
end
