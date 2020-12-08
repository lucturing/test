module Mutations
  module Admin
    class CreateContentUpdate < BaseMutation
      argument :app_version, ID, required: true
      argument :title, String, required: true
      argument :body, String, required: true
      argument :image_url, String, required: true

      field :content_update, Types::AdminContentUpdateType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(app_version:, title:, body:, image_url:)
        unless current_admin
          return(
            OpenStruct.new(
              content_update: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        update =
          ContentUpdate.create(
            app_version: app_version.to_s.gsub('.', '').to_i,
            title: title,
            body: body,
            creator: current_admin,
            image_url: image_url
          )

        if update.persisted?
          OpenStruct.new(content_update: update, errors: [])
        else
          OpenStruct.new(content_update: update, errors: model_errors(update))
        end
      end
    end
  end
end
