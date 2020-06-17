module Types
  class CardType < BaseObject
    description 'A debit card record'

    field :id, ID, null: true
    field :account, [Types::AccountType], null: true
    field :activated_at, String, null: true
    def activated_at
      @object.activated_at&.iso8601
    end

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :last_four, Int, null: true
    field :status, String, null: true

    field :user, Types::UserType, null: true
  end
end
