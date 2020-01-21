module Types
  class TransactionType < BaseObject
    description 'A transaction record'

    field :account, Types::AccountType, null: true
    field :amount_in_cents, Integer, null: true
    field :occurred_at, String, null: true
    def occurred_at
      @object.occurred_at&.iso8601
    end

    field :id, ID, null: true
    field :memos, [Types::MemoType], null: true
    field :name, String, null: true
    field :pending, Boolean, null: true
  end
end
