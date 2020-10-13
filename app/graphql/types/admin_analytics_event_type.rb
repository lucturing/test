module Types
  class AdminAnalyticsEventType < BaseObject
    field :id, ID, null: true
    field :data,
          String,
          null: true,
          description: 'JSON stringified metadata about the analytic event'
    def data
      @object.data.to_json.to_s
    end
    field :ip_address,
          String,
          null: true, description: 'The IP address the event was recorded from'
    field :name, String, null: true, description: 'The name of the event'

    field :processed_at,
          String,
          null: true,
          description: 'The timestamp of when the event was processed'
    def processed_at
      @object.processed_at&.iso8601
    end
    field :created_at,
          String,
          null: true, description: 'The timestamp of when the event was created'
    def created_at
      @object.created_at&.iso8601
    end

    field :name, String, null: true, description: 'The name of the event'

    field :source, String, null: true, description: 'The event source'
    field :target, String, null: true, description: 'The event target'
  end
end
