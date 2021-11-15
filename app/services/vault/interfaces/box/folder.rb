module Vault
  module Interfaces
    module Box
      class Folder < Base
        RESOURCE = '/2.0/folders'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create(params:)
          params = OpenStruct.new(params)
          client.post(
            resource: RESOURCE,
            data: {
              name: params.folder_name,
              parent: {
                id: params.parent_folder_id
              }
            }
          )
        end
      end
    end
  end
end
