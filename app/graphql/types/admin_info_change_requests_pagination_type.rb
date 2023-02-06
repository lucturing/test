module Types
  class AdminInfoChangeRequestsPaginationType < BaseObject
    description 'Paginated information change requests for admins'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :info_change_requests, [Types::AdminInfoChangeRequestType], null: true
    field :status, String, null: true
    field :page, Integer, null: true
    field :page_count, Integer, null: true
  end
end
