module Types
  class DisbursementType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :to, Types::Union::TransferrableSource, null: true
    field :to_id, ID, null: true
    field :to_type, String, null: true
  end
end
