module Types
  class SharedSplitDataType < BaseObject
    description 'Bill info shared split data'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :userId, ID, null: true
    field :percentage, Integer, null: true
  end
end
