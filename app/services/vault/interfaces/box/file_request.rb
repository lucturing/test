module Vault
  module Interfaces
    module Box
      class FileRequest < Base
        RESOURCE = '/2.0/file_requests'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create_from_template(id:, params:)
          params = OpenStruct.new(params)
          client.post(
            resource: "#{RESOURCE}/#{id}/copy",
            data: {
              folder: {
                id: params.folder_id,
                type: 'folder'
              }
            }
          )
        end
      end
    end
  end
end
