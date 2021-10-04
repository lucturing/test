require 'aws-sdk-s3'

module SecureFiles
  class CxUploader
    attr_reader :file, :cx_email, :creator

    def self.client
      Aws::S3::Resource.new(
        region: ENV['S3_USER_REGION'],
        credentials:
          Aws::Credentials.new(ENV['S3_USER_KEY'], ENV['S3_USER_SECRET'])
      )
    end

    def self.get_object_for(key)
      client
        .bucket(ENV['S3_USER_BUCKET'])
        .objects
        .select { |item| item.key == key }
        .first
    end

    def self.get_url_for(key)
      get_object_for(key)&.presigned_url(:get)
    end

    def initialize(file: nil, cx_email: nil, creator: nil)
      @file = file
      @cx_email = cx_email
      @creator = creator
    end

    def process
      file_name =
        "#{Time.now.utc.to_i}-#{file.original_filename.gsub(' ', '_')}"
      obj = bucket.object(file_name)
      resp = obj.upload_file(file.tempfile)
      CxAttachment.create!(
        cx_email: cx_email,
        file_name: file_name,
        admin: creator
      )
    end

    def bucket
      client.bucket(ENV['S3_USER_BUCKET'])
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
