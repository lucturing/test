module Types
  class AdminCardEventType < Types::CardEventType
    field :raw_data, GraphQL::Types::JSON, null: true
    def raw_data
      @object.raw_card_event&.raw_response
    end
  end
end
