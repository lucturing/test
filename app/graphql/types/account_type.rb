module Types
  class AccountType < BaseObject
    description 'An account record'

    field :id, ID, null: true
    field :last_four, Int, null: true
    field :balance, Int, null: true
    def balance
      @object.raw_balance_data&.balance.to_i
    end

    field :balance_without_pending, Int, null: true
    def balance
      @object.raw_balance_data&.balance_without_pending.to_i
    end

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
      @object.product&.name
    end

    field :raw_account_number, String, null: true
    def raw_account_number
      if @object.decryption_authorized(@context[:current_user])
        @object.decrypted_account_number(
          decrypter: @context[:current_user],
          reason: 'client request'
        )
      else
        nil
      end
    end

    field :routing_number, String, null: true
    def routing_number
      '031101169'
    end

    field :user_id, ID, null: true
  end
end
