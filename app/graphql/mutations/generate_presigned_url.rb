module Mutations
  class GeneratePresignedUrl < BaseMutation
    description 'Generate a presigned URL to be used for image uploads'

    argument :extension,
             Types::Enum::ImageType,
             required: true,
             description: 'image extension to generate a URL for'

    field :url,
          String,
          null: true,
          description: 'The presigned URL to be used for uploading'

    field :errors, [Types::ErrorType], null: false

    def resolve(extension:)
      unless current_user
        return(
          OpenStruct.new(
            url: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      filename = "#{current_user.id}_#{Time.current.to_i}.#{extension}"

      return(
        OpenStruct.new(
          url: SecureFiles::UserUpload.presigned_upload_url(filename: filename),
          errors: []
        )
      )
    end
  end
end
