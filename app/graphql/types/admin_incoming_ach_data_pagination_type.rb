module Types
  class AdminIncomingAchDataPaginationType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :incoming_ach_data, [Types::AdminIncomingAchDatumType], null: true
    field :page, Integer, null: true
    field :page_count, Integer, null: true
  end
end
