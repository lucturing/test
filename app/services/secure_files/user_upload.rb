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

      def proxy_download_url(
        file_key:,
        width: 700,
        height: 700,
        cdn: false,
        no_resize: false
      )
        url = "s3://#{ENV['S3_USER_BUCKET']}/#{file_key}"
        encoded_url =
          Base64.urlsafe_encode64(url).gsub('=', '').scan(/.{1,16}/).join('/')

        allowed_extensions = %w[png jpg jpeg gif]
        derived_ext = file_key.split('.').last
        extension =
          if derived_ext && derived_ext.in?(allowed_extensions)
            derived_ext
          else
            'png'
          end
        path = no_resize ? '' : "/resize:fit:#{width}:#{height}"
        path += "/strip_metadata:true/#{encoded_url}.#{extension}"
        signed_path = "/#{signature(path)}#{path}"
        if cdn
          "#{ENV['IMGPROXY_CDN_URL']}#{signed_path}"
        else
          "#{ENV['IMGPROXY_URL']}#{signed_path}"
        end
      end

      private

      def signature(path)
        key = [ENV['IMGPROXY_KEY']].pack('H*')
        salt = [ENV['IMGPROXY_SALT']].pack('H*')
        digest = OpenSSL::Digest.new('sha256')
        Base64
          .urlsafe_encode64(OpenSSL::HMAC.digest(digest, key, "#{salt}#{path}"))
          .gsub('=', '')
      end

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
