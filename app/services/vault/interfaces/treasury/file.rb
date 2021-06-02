module Vault
  module Interfaces
    module Treasury
      class File < Base
        RESOURCE = '/file'
        attr_accessor :response

        def get(id:)
          client.get(resource: RESOURCE + "/#{id}")
        end

        def create(file:, content_type: 'image/jpeg')
          @response ||=
            Vault::Responses::TreasuryPrime.new(
              client.write_connection.post do |req|
                req.url client.format_url(RESOURCE)
                req.headers['Content-Type'] = content_type
                req.body = ::File.read(file.tempfile)
              end
            )
        end
      end
    end
  end
end
