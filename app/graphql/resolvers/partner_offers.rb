module Resolvers
  class PartnerOffers < BaseResolver
    type [Types::PartnerOfferType], null: true

    def resolve
      return PartnerOffer.none unless current_user

      PartnerOffer.active.order(:position)
    end
  end
end
