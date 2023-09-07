require 'aws-sdk-s3'

module SecureFiles
  class UserCsvUploader
    EXPIRY_LIMIT = 60 * 60 * 24 * 7 # 7 days
    attr_reader :file, :report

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

    def self.get_url_for(key, expires_in: EXPIRY_LIMIT)
      limit = expires_in.presence || EXPIRY_LIMIT

      get_object_for(key)&.presigned_url(
        :get,
        expires_in: limit,
        response_content_type: 'text/csv'
      )
    end

    def initialize(file: nil, report: nil)
      @file = file
      @report = report
    end

    def process
      file_name = "#{Time.current.to_i}-#{File.basename(file)}"
      obj = bucket.object(file_name)
      resp = obj.upload_file(file)
      report.update(output_url: file_name)
    end

    def bucket
      client.bucket(ENV['S3_USER_BUCKET'])
    end

    def client
      @client ||= UserCsvUploader.client
    end
  end
end
