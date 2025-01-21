module Box
  class Backfiller
    attr_reader :successful, :failed

    def initialize
      @successful = {}
      @failed = []
    end

    def folder_names
      @folder_names ||= Dir.entries('/Users/Kevin/Downloads/box-mr-2').select do |f|
        f.include?('EST')
      end
    end

    def process(lower: nil, upper: nil)
      total = folder_names.count
      current = 0

      folder_names.map do |folder_name|
        current += 1
        next if upper && current >= upper
        next if lower && current < lower

        puts ''
        puts '*****************'
        puts ''
        puts "Processing #{current}/#{total}"
        puts ''
        puts '*****************'
        puts ''

        file_prefix = folder_name.gsub(/\s/, '-').gsub(':', '-')
        i = 0
        asset_keys = []
        Dir["/Users/Kevin/Downloads/box-mr-2/#{folder_name}/*"].map do |file_name|
          i += 1
          new_name = 'box-mr-' + file_prefix + i.to_s + File.extname(file_name)

          obj = bucket.object(new_name)
          r = obj.upload_file(file_name)
          if r
            asset_keys << new_name
          else
            @failed << file_name
          end
        end

        @successful[folder_name] = asset_keys
      end

      File.write(
        "/Users/Kevin/Downloads/box-mr-2/#{Time.current.to_i}-successful_assets.json", @successful.to_json
      )
      File.write(
        "/Users/Kevin/Downloads/box-mr-2/#{Time.current.to_i}-failed_assets.json", @failed.to_json
      )
    end

    def bucket
      @bucket ||= upload_client.bucket(ENV['S3_USER_BUCKET'])
    end

    def upload_client
      @upload_client ||= Aws::S3::Resource.new(
        region: ENV['S3_USER_REGION'],
        credentials:
          Aws::Credentials.new(ENV['S3_USER_KEY'], ENV['S3_USER_SECRET'])
      )
    end
  end
end
