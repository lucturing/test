module Types
  class AdminCardEventsPaginationType < BaseObject
    description 'Paginated card events'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :card_events, [Types::AdminCardEventType], null: true
    field :page_count, Integer, null: true
    field :total_card_events, Integer, null: true
  end
end
