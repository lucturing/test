module Types
  class AdminUsersPaginationType < BaseObject
    description 'The users and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :users, [Types::AdminUserType], null: true
    field :page_count, Integer, null: true
  end
end
