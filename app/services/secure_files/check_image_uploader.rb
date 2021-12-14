require 'aws-sdk-s3'

module SecureFiles
  class CheckImageUploader
    attr_reader :file

    class << self
      def presigned_upload_url(filename:)
        url, _ =
          Aws::S3::Presigner
            .new(client: presign_client)
            .presigned_request(
              :put_object,
              bucket: ENV['S3_CD_BUCKET'],
              key: filename,
              expires_in: 5.minutes.in_seconds
            )
        url
      end

      def presign_client
        @presign_client ||=
          Aws::S3::Client.new(
            region: ENV['S3_CD_REGION'],
            credentials:
              Aws::Credentials.new(ENV['S3_CD_KEY'], ENV['S3_CD_SECRET'])
          )
      end

      def client
        Aws::S3::Resource.new(
          region: ENV['S3_CD_REGION'],
          credentials:
            Aws::Credentials.new(ENV['S3_CD_KEY'], ENV['S3_CD_SECRET'])
        )
      end

      def get_object_for(key)
        client
          .bucket(ENV['S3_CD_BUCKET'])
          .objects
          .select { |item| item.key == key }
          .first
      end

      def get_url_for(key)
        get_object_for(key)&.presigned_url(:get)
      end
    end

    def initialize(file: nil)
      @file = file
    end

    def process
      obj = bucket.object(file_name)
      resp = obj.upload_file(file.tempfile)
      { file_name: file_name, response: resp }
    end

    def file_name
      @file_name ||=
        "#{Time.now.utc.to_i}-#{file.original_filename.gsub(' ', '_')}"
    end

    def bucket
      client.bucket(ENV['S3_CD_BUCKET'])
    end

    def client
      @client ||= CheckImageUploader.client
    end
  end
end
