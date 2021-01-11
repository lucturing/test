require 'aws-sdk-s3'

module SecureFiles
  class AdminReportUploader
    EXPIRY_LIMIT = 60*60*12 # 12 hours
    attr_reader :file, :report

    def self.client
      Aws::S3::Resource.new(
        region: ENV['S3_CX_REGION'],
        credentials: Aws::Credentials.new(ENV['S3_CX_KEY'], ENV['S3_CX_SECRET'])
      )
    end

    def self.get_object_for(key)
      client.bucket(ENV['S3_CX_BUCKET']).objects.select do |item|
        item.key == key
      end.first
    end

    def self.get_url_for(key)
      get_object_for(key)&.presigned_url(:get, expires_in: EXPIRY_LIMIT)
    end

    def initialize(file: nil, report: nil,)
      @file = file
      @report = report
    end

    def process
      file_name =
        "#{Time.now.utc.to_i}-#{file.original_filename.gsub(' ', '_')}"
      obj = bucket.object(file_name)
      resp = obj.upload_file(file.tempfile)
      report.update(output_url: file_name)
    end

    def bucket
      client.bucket(ENV['S3_CX_BUCKET'])
    end

    def client
      @client ||= AdminReportUploader.client
    end
  end
end
# SecureFiles::AdminReportUploader.get_url_for(report.output_url)