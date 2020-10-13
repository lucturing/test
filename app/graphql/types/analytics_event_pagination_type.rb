module Types
  class AnalyticsEventPaginationType < BaseObject
    description 'A response of the analytics event query with pagination and record data'

    field :id, ID, null: true, description: 'A random ID for apollo'
    def id
      SecureRandom.hex
    end

    field :events,
          [Types::AdminAnalyticsEventType],
          null: true, description: 'The collection of events'
    field :page_count,
          Integer,
          null: true, description: 'How many pages of data exist in this set'
    field :user,
          Types::AdminUserType,
          null: true, description: 'The user events are queried for'
  end
end
