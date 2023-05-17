module Types
  class SystemLogType < BaseObject
    description 'A record for a system log'

    field :id, ID, null: true
    field :zeta_context, String, null: true, method: :context
    field :data, String, null: true
    def data
      @object.data&.to_json
    end
    field :event, String, null: true
    field :message, String, null: true
    field :source_type, String, null: true
    field :source_id, Integer, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end
