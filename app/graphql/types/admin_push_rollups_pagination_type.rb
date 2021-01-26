module Types
  class AdminPushRollupsPaginationType < BaseObject
    description 'Admin push notification rollups and page count'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :push_rollups, [Types::AdminPushRollupsType], null: true
    field :page_count, Integer, null: true
  end
end
