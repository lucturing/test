module Mutations
  module Admin
    class EditContentUpdate < BaseMutation
      argument :id, ID, required: true
      argument :title, String, required: false
      argument :body, String, required: false
      argument :app_version, String, required: false
      argument :image_url, String, required: false

      field :content_update, Types::AdminContentUpdateType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, app_version: nil, title: nil, body: nil, image_url: nil)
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

        if app_version.present?
          update.app_version = app_version.to_s.gsub('.', '').to_i
        end
        update.title = title if title.present?
        update.body = body if body.present?
        update.image_url = image_url if image_url.present?

        if update.save
          OpenStruct.new(content_update: update, errors: [])
        else
          OpenStruct.new(content_update: update, errors: model_errors(update))
        end
      end
    end
  end
end
