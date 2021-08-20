module Types
  class AdminCxComplaintPaginationType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :complaints, [Types::AdminCxComplaintType], null: true
    field :page_count, Integer, null: true
  end
end
