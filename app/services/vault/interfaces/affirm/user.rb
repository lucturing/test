module Vault
  module Interfaces
    module Affirm
      class User
        API_NAMESPACE = '/zts_experiments/v1/embedded_virtual_card/api'
        attr_reader :client

        def initialize(client: nil)
          @client = client || Vault::Client.new(context: nil).affirm_adapter
        end

        def get_status(user:)
          client.get(resource: "#{API_NAMESPACE}/module/#{user.universal_id}")
        end

        def create(user:)
          client.post(
            resource: "#{API_NAMESPACE}/user",
            data: {
              partner_user_id: user.universal_id,
              phone_number: user.phone_number,
              first_name: user.first_name,
              last_name: user.last_name,
              email: user.email,
              address_line_1: user.profile.address.street_line_1,
              address_line_2: user.profile.address.street_line_2,
              zip_code: user.profile.address.postal_code,
              city: user.profile.address.city,
              state: user.profile.address.state
            }.compact
          )
        end
      end
    end
  end
end
