module Types
  class FeeType < BaseObject
    field :id, String, null: true, description: 'The fee name'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of the fee'
  end
end
