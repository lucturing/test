require 'uri'

module Mutations
  module Admin
    class EditPartnerOffer < BaseMutation
      argument :id,
               ID,
               required: true,
               description: 'The ID of the offer being edited'
      argument :active,
               Boolean,
               required: false,
               description: 'If this partner offer should be active'

      argument :body,
               String,
               required: false,
               description: 'The offer body of the offer'
      argument :title, String, required: false, description: 'The offer title'
      argument :description,
               String,
               required: false,
               description: 'The short description of the offer'
      argument :position,
               Integer,
               required: false,
               description:
                 'The internal ordering position of the offer relative to others. non-unique'
      argument :image_url,
               String,
               required: false,
               description: 'The image displayed for this offer'
      argument :cta_copy,
               String,
               required: false,
               description: 'The language on the CTA button'
      argument :cta_url,
               String,
               required: false,
               description:
                 'The web location that clicking the CTA navigates to'

      field :partner_offer, Types::PartnerOfferType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        active: true,
        body: nil,
        title: nil,
        description: nil,
        position: nil,
        image_url: nil,
        cta_copy: nil,
        cta_url: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              partner_offer: nil,
              errors: [
                error_response('admin', 'You dont have the right, no no no.')
              ]
            )
          )
        end

        offer = PartnerOffer.find_by(id: id)
        unless offer
          return(
            OpenStruct.new(
              partner_offer: nil,
              errors: [error_response('id', 'That offer could not be found')]
            )
          )
        end

        errors = []

        if cta_url
          unless cta_url =~ /\A#{URI.regexp(%w[http https])}\z/
            errors << { cta_url: 'Must be a valid url that uses https.' }
          end
        end

        if errors.present?
          return(
            OpenStruct.new(
              partner_offer: nil,
              errors:
                errors.map { |e| error_response(e.keys.first, e.values.first) }
            )
          )
        end

        offer.active = active if active != nil
        offer.body = body if body.present?
        offer.title = title if title.present?
        offer.description = description if description.present?
        offer.cta_url = cta_url if cta_url.present?
        offer.cta_copy = cta_copy if cta_copy.present?
        offer.image_url = image_url if image_url.present?
        offer.position = position

        if offer.save
          return OpenStruct.new(partner_offer: offer, errors: [])
        else
          return OpenStruct.new(partner_offer: nil, errors: model_errors(offer))
        end
      end
    end
  end
end
