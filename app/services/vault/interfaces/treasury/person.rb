module Vault
  module Interfaces
    module Treasury
      class Person < Base
        RESOURCE = '/person'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def update(id:, params:)
          data = OpenStruct.new(params)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: {
              email: data.email,
              phone_number: data.phone_number,
              physical_address: data.physical_address&.compact.presence,
              mailing_address: data.mailing_address&.compact.presence
            }.compact
          )
        end
      end
    end
  end
end
