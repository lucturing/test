module Types
  class PartnerOfferType < BaseObject
    description 'An offer from a Zeta Partner'

    field :id, ID, null: true, description: 'The ID of the offer'
    field :body, String, null: true, description: 'The body of the offer'
    field :cta_copy, String, null: true, description: 'The CTA link language'
    field :cta_url, String, null: true, description: 'The CTA link location'
    field :description,
          String,
          null: true,
          description: 'The offer description (long)'
    field :image_url,
          String,
          null: true,
          description: 'The URL of the image asset'
    field :title, String, null: true, description: 'The title of the offer'

    field :created_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'Timestamp of when the offer was created'
    field :updated_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'Timestamp of when the offer was last updated'
    field :active, Boolean, null: true, description: 'If the offer is active'
    field :position,
          Int,
          null: true,
          description:
            'The numerical position order of the offer relative to other offers'
  end
end
