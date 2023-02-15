module Mutations
  module Admin
    class EditContentUpdate < BaseMutation
      argument :id, ID, required: true
      argument :title, String, required: false
      argument :body, String, required: false
      argument :app_version, String, required: false
      argument :image_url, String, required: false
      argument :segment, String, required: false

      field :content_update, Types::AdminContentUpdateType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        app_version: nil,
        title: nil,
        body: nil,
        image_url: nil,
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
        update = ContentUpdate.find_by(id: id)
        unless update
          return(
            OpenStruct.new(
              content_update: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        params = {
          app_version:
            app_version.present? ? app_version.to_s.gsub('.', '').to_i : nil,
          title: title.presence,
          body: body.presence,
          image_url: image_url.presence,
          segment: segment.presence
        }.compact

        if update.update(**params)
          OpenStruct.new(content_update: update, errors: [])
        else
          OpenStruct.new(content_update: update, errors: model_errors(update))
        end
      end
    end
  end
end
