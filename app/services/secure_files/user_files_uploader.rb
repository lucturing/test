require 'aws-sdk-s3'

module SecureFiles
  class UserFilesUploader
    class << self
      def client
        Aws::S3::Resource.new(
          region: ENV['S3_CX_REGION'],
          credentials:
            Aws::Credentials.new(ENV['S3_CX_KEY'], ENV['S3_CX_SECRET'])
        )
      end

      def get_object_for(key)
        client
          .bucket(ENV['S3_CX_BUCKET'])
          .objects
          .select { |item| item.key == key }
          .first
      end

      def get_url_for(key)
        get_object_for(key)&.presigned_url(:get)
      end
    end

    attr_reader :file, :cx_email, :creator

    def initialize(file:, file_name:)
      @file = file
    end

    def process
      to_use = "#{Time.current.to_i}-#{file_name}"
      obj = bucket.object(to_use)
      resp = obj.upload_file(file.tempfile)
    end

    def bucket
      client.bucket(ENV['S3_CX_BUCKET'])
    end

    def client
      @client ||= CxUploader.client
    end
  end
end
