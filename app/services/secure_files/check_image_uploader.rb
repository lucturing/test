require 'aws-sdk-s3'

module SecureFiles
  class CheckImageUploader
    attr_reader :file

    class << self
      def client
        Aws::S3::Resource.new(
          region: ENV['S3_CD_REGION'],
          credentials:
            Aws::Credentials.new(ENV['S3_CD_KEY'], ENV['S3_CD_SECRET'])
        )
      end

      def get_object_for(key)
        client.bucket(ENV['S3_CD_BUCKET']).objects.select do |item|
          item.key == key
        end.first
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
