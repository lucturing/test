module Types
  class DisbursementType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    def amount_in_cents
      @object['amountInCents']
    end

    field :effects, [Types::DisbursementEffectType], null: true
  end
end
