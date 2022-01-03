module Types
  class CardEventType < BaseObject
    description 'A card event record'

    field :id, ID, null: true, description: "The card event's unique identifier"
    field :card_id,
          ID,
          null: true,
          description:
            'The zeta card id that is the source of the card event. if nil the card_id is not the source.'
    field :merchant_id,
          ID,
          null: true,
          description:
            'Merchant id. If nil merchant is not the source of the card event'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of the card event in cents'
    field :currency,
          String,
          null: true,
          description: 'Currency type of the card event'
    field :user_id, ID, null: true, description: 'the card owners id'
    def user_id
      card = Card.find_by(id: @object.card_id)
      card.user_id
    end
  end
end
