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

    field :atm_network, String, null: true
    field :atm_network_fee_in_cents, Integer, null: true
    field :decline_reason, String, null: true
    field :eligible_fee_type, String, null: true
    field :enriched_at, GraphQL::Types::ISO8601DateTime, null: true
    field :external_created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :external_updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :message_type, String, null: true
    field :network, String, null: true
    field :network_created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :owner_notified_at, GraphQL::Types::ISO8601DateTime, null: true
    field :processor, String, null: true
    field :skip_fees, Boolean, null: true
    field :status, String, null: true
    field :external_bank_id, String, null: true
    field :external_card_id, String, null: true
    field :external_id, String, null: true
    field :external_org_id, String, null: true
    field :trace_id, String, null: true
    field :tran_id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true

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
