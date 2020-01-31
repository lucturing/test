module Types
  class CardType < BaseObject
    description 'A debit card record'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :activated_at, String, null: true
    def activated_at
      @object.activated_at&.iso8601
    end

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :expiry_date, String, null: true
    def expiry_date
      @object.expiry_date&.iso8601
    end

    field :number, String, null: true
    field :status, String, null: true
  end
end
