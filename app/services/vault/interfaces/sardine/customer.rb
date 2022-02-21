module Vault
  module Interfaces
    module Sardine
      class Customer < Base
        RESOURCE = '/v1/customers'

        def submit_onboarding_info(params: {})
          params = OpenStruct.new(params)

          client.post_via_proxy(
            resource: RESOURCE,
            data: {
              checkpoints: %w[aml customer],
              flow: 'onboarding',
              sessionKey: params.session_key,
              created_at: in_milliseconds(params.created_at),
              customer: {
                id: params.user_id.to_s,
                taxId: params.tin, # we need to proxy this
                firstName: params.first_name,
                lastName: params.last_name,
                dateOfBirth: params.date_of_birth,
                address: {
                  street1: params.street1,
                  street2: params.street2,
                  city: params.city,
                  regionCode: params.state_abbrev,
                  postalCode: params.zipcode
                },
                isEmailVerified: params.email_verified?,
                emailAddress: params.email,
                phone: params.phone_number,
                isPhoneVerified: params.phone_verified?
              }
            }
          )
        end

        def submit_transaction_data(params:)
          params = OpenStruct.new(params)

          client.post_via_proxy(
            resource: RESOURCE,
            data: {
              flow: 'new-transaction',
              sessionKey: params.session_key,
              customer: {
                id: params.user_id.to_s,
                taxId: params.tin, # we need to proxy this
                firstName: params.first_name,
                lastName: params.last_name,
                dateOfBirth: params.date_of_birth,
                address: {
                  street1: params.street1,
                  street2: params.street2,
                  city: params.city,
                  regionCode: params.state_abbrev,
                  postalCode: params.zipcode
                },
                isEmailVerified: params.email_verified?,
                emailAddress: params.email,
                phone: params.phone_number,
                isPhoneVerified: params.phone_verified?
              },
              transaction: {
                createdAtMillis: in_milliseconds(params.created_at),
                id: params.transaction_id,
                amount: params.amount_in_cents.to_f / 100,
                actionType: 'withdraw',
                currencyCode: 'USD',
                # the counterparty
                paymentMethod: {
                  type: 'bank',
                  bank: {
                    accountNumber: params.from_account_number,
                    routingNumber: params.from_routing_number,
                    accountType: params.from_account_type
                  }
                },
                # Our user's account data
                recipient: {
                  source: 'onboarding',
                  paymentMethod: {
                    type: 'bank',
                    bank: {
                      accountNumber: params.to_account_number,
                      routingNumber: params.to_routing_number,
                      accountType: params.to_account_type
                    }
                  }
                }
              }
            }
          )
        end
      end
    end
  end
end
