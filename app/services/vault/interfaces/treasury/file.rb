module Vault
  module Interfaces
    module Treasury
      class File < Base
        RESOURCE = '/file'
        attr_accessor :response

        def get(id:)
          client.get(resource: RESOURCE + "/#{id}")
        end

        def create(file_binary:, content_type: 'image/jpeg')
          temp_file = Tempfile.new([SecureRandom.hex, 'jpg'])
          temp_file.binmode
          temp_file.write(file_binary)
          Vault::Responses::TreasuryPrime.new(
            client.write_connection.post do |req|
              req.url client.format_url(RESOURCE)
              req.headers['Content-Type'] = content_type
              req.body = ::File.read(temp_file)
            end
          )
        end
      end
    end
  end
end
