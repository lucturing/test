module Types
  class AccountType < BaseObject
    description 'An account record'

    field :id, ID, null: true
    field :mask, Int, null: true

    field :cards, [Types::CardType], null: true
    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :initially_funded_at, String, null: true
    def initially_funded_at
      @object.initially_funded_at&.iso8601
    end

    field :product_name, String, null: true
    def product_name
      @object.account_application&.product
    end

    field :raw_account_number, String, null: true
    def raw_account_number
      @object.account_number
    end

    field :routing_number, String, null: true
    field :users, [Types::UserType], null: true

    field :balances, Types::AccountBalancesType, null: true

    field :transferrable_type, String, null: true
    def transferrable_type
      'Account'
    end
  end
end
