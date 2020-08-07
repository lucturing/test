module Types
  class AccountBalancesType < BaseObject
    description 'The balance segments of an account'
    field :id, ID, null: true
    field :total_current_balance, Integer, null: true
    field :total_balance, Integer, null: true
    field :savings_balance, Integer, null: true
    field :checking_balance, Integer, null: true
    field :available_checking_balance, Integer, null: true
    field :bill_reserve_target_balance, Integer, null: true
    field :bill_reserve_balance, Integer, null: true
    field :last_updated_at, String, null: true
    def last_updated_at
      @object.last_updated_at&.iso8601
    end
  end
end
