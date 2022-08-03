module Types
  class AdminCardEventsPaginationType < BaseObject
    description 'Paginated card events'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :card_events, [Types::CardEventType], null: true
    field :page_count, Integer, null: true
  end
end
