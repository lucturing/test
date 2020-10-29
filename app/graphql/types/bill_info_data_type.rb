module Types
  class BillInfoDataType < BaseObject
    description 'Bill info data'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :name, String, null: true
    field :amountInCents, Integer, null: true
  end
end
