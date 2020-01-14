module Types
  class TransactionType < BaseObject
    description 'A transaction record'

    field :account, Types::AccountType, null: true
    field :activity_type, String, null: true
    field :amount_in_cents, Integer, null: true
    field :authorized_at, String, null: true
    def authorized_at
      @object.authorized_at&.iso8601
    end

    field :billing_amount_in_cents, Integer, null: true
    field :billing_currency_code, Integer, null: true
    field :description, String, null: true
    field :id, ID, null: true
    field :memos, [Types::MemoType], null: true
    field :merchant_desc, String, null: true
    field :name, String, null: true
    field :posted_at, String, null: true
    def posted_at
      @object.posted_at&.iso8601
    end

    field :settle_amount_in_cents, Integer, null: true
    field :settle_currency_code, Integer, null: true
  end
end
