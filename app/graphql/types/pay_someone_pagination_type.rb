module Types
  class PaySomeonePaginationType < BaseObject
    field :page, Integer, null: true
    field :per_page, Integer, null: true
    field :total, Integer, null: true
    field :payments, [Types::Union::PaySomeoneType], null: true
  end
end
