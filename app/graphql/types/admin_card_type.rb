module Types
  class AdminCardType < CardType
    field :fee_code,
          String,
          null: true,
          description: 'The fee code card from issuing'
    field :fee_override_reason,
          String,
          null: true,
          description: 'The reason we overrode any fees applicable '
    field :replaces_card_id,
          ID,
          null: true,
          description: 'The ID of the card that this card replaced'
  end
end
