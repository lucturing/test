module Types
  class CardProductType < BaseObject
    description 'User-facing information about a given card product'

    field :primary_color,
          String,
          null: true,
          description:
            'The background color of the card to display. Hexcode without the prefixed #'
    field :secondary_color,
          String,
          null: true,
          description:
            'The secondary (or text) color of the card. Hexcode without the prefixed #'
    field :icon_top_color,
          String,
          null: true,
          description: 'The Heart icon top color. Hex without the #'
    field :icon_bottom_color,
          String,
          null: true,
          description: 'The Heart icon bottom color. Hex without the #'
    field :modality,
          String,
          null: true,
          description: 'The modality of the card. Either physical or virtual'
  end
end
