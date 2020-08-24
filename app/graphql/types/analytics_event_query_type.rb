module Types
  class AnalyticsEventQueryType < BaseObject
    description 'A response of the analytics event query with pagination and record data'

    field :id, ID, null: true, description: 'A random ID for apollo'
    def id
      SecureRandom.hex
    end

    field :events,
          [Types::AnalyticsEventType],
          null: true, description: 'The collection of events'
    field :per_page,
          Integer,
          null: true, description: 'How many results per page'
    field :page,
          Integer,
          null: true, description: 'What page of results returned'
    field :total_pages,
          Integer,
          null: true, description: 'How many pages of data exist in this set'
  end
end
