module Mutations
  module Admin
    class CreateContentUpdate < BaseMutation
      argument :app_version, ID, required: true
      argument :title, String, required: true
      argument :body, String, required: true
      argument :image_url, String, required: true
      argument :cta_text, String, required: false
      argument :cta_location, String, required: false
      argument :segment, String, required: false

      field :content_update, Types::AdminContentUpdateType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        app_version:,
        title:,
        body:,
        image_url:,
        cta_text: nil,
        cta_location: nil,
        segment: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              content_update: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        params = {
          app_version: app_version.to_s.gsub('.', '').to_i,
          title: title,
          body: body,
          creator: current_admin,
          image_url: image_url,
          cta_text: cta_text,
          cta_location: cta_location,
          segment: segment.presence
        }.compact

        update = ContentUpdate.create(**params)

        if update.persisted?
          OpenStruct.new(content_update: update, errors: [])
        else
          OpenStruct.new(content_update: update, errors: model_errors(update))
        end
      end
    end
  end
end
