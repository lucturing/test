module Types
  class AccountBalancesType < BaseObject
    description 'The balance segments of an account'

    field :total_balance, Integer, null: true
    field :savings_balance, Integer, null: true
    field :checking_balance, Integer, null: true
    field :bill_reserve_balance, Integer, null: true
  end
end
