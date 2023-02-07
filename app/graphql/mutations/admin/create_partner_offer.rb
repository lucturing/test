require 'uri'

module Mutations
  module Admin
    class CreatePartnerOffer < BaseMutation
      argument :active,
               Boolean,
               required: false,
               description: 'If this partner offer should be active'

      argument :body,
               String,
               required: true,
               description: 'The offer body of the offer'
      argument :title, String, required: true, description: 'The offer title'
      argument :description,
               String,
               required: true,
               description: 'The short description of the offer'
      argument :position,
               Integer,
               required: false,
               description:
                 'The internal ordering position of the offer relative to others. non-unique'
      argument :image_url,
               String,
               required: true,
               description: 'The image displayed for this offer'
      argument :cta_copy,
               String,
               required: true,
               description: 'The language on the CTA button'
      argument :cta_url,
               String,
               required: true,
               description:
                 'The web location that clicking the CTA navigates to'

      field :partner_offer, Types::PartnerOfferType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        active: true,
        body:,
        title:,
        description:,
        position: nil,
        image_url:,
        cta_copy:,
        cta_url:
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

        errors = []
        errors << { body: 'Must be a non-empty string' } unless body.present?

        errors << { title: 'Must be a non-empty string' } unless title.present?

        unless description.present?
          errors << { description: 'Must be a non-empty string' }
        end

        unless cta_copy.present?
          errors << { cta_copy: 'Must be a non-empty string' }
        end

        unless cta_url.present?
          errors << { cta_url: 'Must be a non-empty string' }
        end

        unless cta_url =~ /\A#{URI.regexp(%w[http https])}\z/
          errors << { cta_url: 'Must be a valid url that uses https.' }
        end
        unless image_url =~ /\A#{URI.regexp(%w[http https])}\z/
          errors << { image_url: 'Must be a valid url that uses https.' }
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

        offer =
          PartnerOffer.create(
            active: active,
            body: body,
            title: title,
            description: description,
            position: position,
            image_url: image_url,
            cta_copy: cta_copy,
            cta_url: cta_url
          )

        if offer.persisted?
          return OpenStruct.new(partner_offer: offer, errors: [])
        else
          return OpenStruct.new(partner_offer: nil, errors: model_errors(offer))
        end
      end
    end
  end
end
