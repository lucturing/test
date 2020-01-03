module Types
  class AccountType < BaseObject
    description 'An account record'

    field :id, ID, null: true
    field :last_four, Int, null: true
    field :balance, Int, null: true
    field :balance_without_pending, Int, null: true
  end
end
