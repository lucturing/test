module Types
  class BillInfoType < BaseObject
    description 'Bill info for a relationship'

    field :id, ID, null: true
    field :data, [Types::BillInfoDataType], null: true
    field :shared_split_data, [Types::SharedSplitDataType], null: true
  end
end
