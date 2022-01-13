module Types
  class LinkLogPaginationType < BaseObject
    description 'The link logs and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :link_logs, [Types::LinkLogType], null: true
    field :page_count, Integer, null: true
  end
end
