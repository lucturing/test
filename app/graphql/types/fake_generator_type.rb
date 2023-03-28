module Types
  class FakeGeneratorType < BaseObject
    description 'A fake generator job'

    field :id, ID, null: true
    field :result_data, String, null: true
    def result_data
      @object.result_data&.to_json
    end

    field :processed_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end
