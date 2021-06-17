module Vault
  module Interfaces
    module Treasury
      class Person < Base
        RESOURCE = '/person'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end
      end
    end
  end
end
