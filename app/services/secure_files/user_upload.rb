require 'aws-sdk-s3'

module SecureFiles
  class UserUpload
    class << self
      def presigned_upload_url(filename:)
        url, _ =
          Aws::S3::Presigner
            .new(client: client)
            .presigned_request(
              :put_object,
              bucket: ENV['S3_USER_BUCKET'],
              key: filename,
              expires_in: 5.minutes.in_seconds
            )
        url
      end

      def presigned_download_url(filename:)
        url, _ =
          Aws::S3::Presigner
            .new(client: client)
            .presigned_request(
              :put_object,
              bucket: ENV['S3_USER_BUCKET'],
              key: filename,
              expires_in: 1.hour.in_seconds
            )
        url
      end

      private

      def client
        @client ||=
          Aws::S3::Client.new(
            region: ENV['S3_USER_REGION'],
            credentials:
              Aws::Credentials.new(ENV['S3_USER_KEY'], ENV['S3_USER_SECRET'])
          )
      end
    end
  end
end
