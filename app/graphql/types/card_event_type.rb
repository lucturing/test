module Types
  class CardEventType < BaseObject
    description 'A card event record'

    field :id, ID, null: true, description: "The card event's unique identifier"
    field :card_id,
          ID,
          null: true,
          description: 'The ID of the zeta issued card'
    field :merchant_id,
          ID,
          null: true,
          description: 'The ID of the merchant where the zeta card was used'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of the card event in cents'
    field :currency,
          String,
          null: true,
          description: 'Currency type of the card event'

    field :user_id, ID, null: true, description: 'the card owners ID'
    def user_id
      @object.user.id
    end

    field :full_name,
          String,
          null: true,
          description: 'The card owners first and last name'
    def full_name
      @object.user.name
    end

    field :card_modality,
          String,
          null: true,
          description: 'The type of card, e.g. virtual or physical'
    def card_modality
      @object.card.modality
    end
  end
end
