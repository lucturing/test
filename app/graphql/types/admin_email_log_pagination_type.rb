module Types
  class AdminEmailLogPaginationType < BaseObject
    description 'Paginated email logs and page count'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :email_logs, [Types::AdminEmailLogType], null: true
    field :page_count, Integer, null: true
  end
end
