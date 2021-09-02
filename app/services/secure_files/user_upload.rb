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

      def proxy_download_url(file_key:)
        key = [ENV['IMGPROXY_KEY']].pack('H*')
        salt = [ENV['IMGPROXY_SALT']].pack('H*')

        url = "s3://#{ENV['S3_USER_BUCKET']}/#{file_key}"
        encoded_url =
          Base64.urlsafe_encode64(url).tr('=', '').scan(/.{1,16}/).join('/')
        resize = 'fill'
        width = 300
        height = 300
        gravity = 'no'
        enlarge = 1
        extension = 'jpg'
        path =
          "/#{resize}/#{width}/#{height}/#{gravity}/#{enlarge}/#{encoded_url}.#{extension}"
        digest = OpenSSL::Digest.new('sha256')
        hmac =
          Base64
            .urlsafe_encode64(
              OpenSSL::HMAC.digest(digest, key, "#{salt}#{path}")
            )
            .tr('=', '')

        signed_path = "/#{hmac}#{path}"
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
