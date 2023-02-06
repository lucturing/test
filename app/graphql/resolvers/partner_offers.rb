module Resolvers
  class PartnerOffers < BaseResolver
    argument :scope, String, required: false
    type [Types::PartnerOfferType], null: true

    def resolve(scope: 'active')
      return PartnerOffer.none unless current_user || current_admin

      if scope == 'active'
        PartnerOffer.active
      elsif scope == 'archived'
        PartnerOffer.inactive
      else
        PartnerOffer.all
      end.order(:position)
    end
  end
end
