module Types
  class AccountType < BaseObject
    description 'An account record'

    field :id, ID, null: true
    field :last_four, Int, null: true
    field :balance, Int, null: true
    field :balance_without_pending, Int, null: true
    field :cards, [Types::CardType], null: true
    field :product_name, String, null: true
    def product_name
      @object.product&.name
    end
  end
end
