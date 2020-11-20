module Types
  class DisbursementType < BaseObject
    field :id, ID, null: true

    field :effects, [Types::DisbursementEffectType], null: true
  end
end
