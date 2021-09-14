module Mutations
  class GeneratePresignedUrl < BaseMutation
    description 'Generate a presigned URL to be used for image uploads'

    argument :extension,
             String,
             required: true,
             description: 'image extension to generate a URL for'

    field :url,
          String,
          null: true,
          description: 'The presigned URL to be used for uploading'

    field :key,
          String,
          null: true,
          description: 'The key that should be stored on successful upload'

    field :errors, [Types::ErrorType], null: false

    def resolve(extension:)
      unless current_user
        return(
          OpenStruct.new(
            url: nil,
            key: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      filename = "#{current_user.id}_#{Time.current.to_i}.#{extension}"

      return(
        OpenStruct.new(
          url: SecureFiles::UserUpload.presigned_upload_url(filename: filename),
          key: filename,
          errors: []
        )
      )
    end
  end
end
