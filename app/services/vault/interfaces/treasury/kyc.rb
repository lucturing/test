module Vault
  module Interfaces
    module Treasury
      class Kyc < Base
        RESOURCE = '/apply/kyc'

        def get(person_application_id:)
          client.get(resource: "#{RESOURCE}?object_id=#{person_application_id}")
        end

        def all(from:, to: nil)
          paginated_get(from: from, to: to, resource: RESOURCE)
        end
      end
    end
  end
end
