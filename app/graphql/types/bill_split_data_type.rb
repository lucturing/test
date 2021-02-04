module Types
  class BillSplitDataType < BaseObject
    description 'Bill split data'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :userId, ID, null: true
    field :percentage, Integer, null: true
  end
end
