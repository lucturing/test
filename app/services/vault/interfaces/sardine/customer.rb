module Vault
  module Interfaces
    module Sardine
      class Customer < Base
        RESOURCE = '/v1/customers'

        def submit_onboarding_info(params: {})
          params = OpenStruct.new(params)

          client.post(
            resource: RESOURCE,
            data: {
              flow: 'onboarding',
              sessionKey: '280CBF35-B4B0-4193-A111', # is this an us value?
              customer: {
                id: params.user_id,
                taxId: params.tin, # do we need to proxy this? Or detokenize?
                firstName: params.first_name,
                lastName: params.last_name,
                dateOfBirth: params.date_of_birth,
                address: {
                  street1: params.street_address_1,
                  city: params.city,
                  regionCode: params.state_abbrev,
                  postalCode: params.zipcode
                },
                isEmailVerified: params.phone_verified?,
                emailAddress: params.email,
                phone: params.phone_number,
                isPhoneVerified: params.phone_verified?
              }
            }
          )
        end
      end
    end
  end
end
