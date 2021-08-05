module Vault
  module Interfaces
    module Treasury
      class Counterparty < Base
        RESOURCE = '/counterparty'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create(
          payment_method:,
          account_number:,
          routing_number:,
          name_on_account:,
          account_type: nil,
          account_address: nil,
          bank_address: nil,
          bank_name: nil
        )
          case payment_method.to_s
          when 'ach'
            create_ach(
              account_number: account_number,
              routing_number: routing_number,
              account_type: account_type,
              name_on_account: name_on_account
            )
          when 'wire'
            create_wire(
              name_on_account: name_on_account,
              account_number: account_number,
              routing_number: routing_number,
              account_address: account_address,
              bank_address: bank_address,
              bank_name: bank_name
            )
          else
            raise(
              ArgumentError,
              "Don't know how to handle #{payment_method} transfers"
            )
          end
        end

        private

        def create_ach(
          account_number:,
          routing_number:,
          account_type:,
          name_on_account:
        )
          client.post(
            resource: RESOURCE,
            data: {
              name_on_account: name_on_account,
              ach: {
                account_number: account_number,
                routing_number: routing_number,
                account_type: account_type
              }
            }
          )
        end

        def create_wire(
          name_on_account:,
          account_number:,
          routing_number:,
          account_address:,
          bank_address:,
          bank_name:
        )
          client.post(
            resource: RESOURCE,
            data: {
              name_on_account: name_on_account,
              wire: {
                account_number: account_number,
                routing_number: routing_number,
                address_on_account: {
                  street_line_1: account_address.street_line_1,
                  street_line_2: account_address.street_line_2,
                  city: account_address.city,
                  state: account_address.state,
                  postal_code: account_address.postal_code
                },
                bank_address: {
                  street_line_1: bank_address.street_line_1,
                  street_line_2: bank_address.street_line_2,
                  city: bank_address.city,
                  state: bank_address.state,
                  postal_code: bank_address.postal_code
                },
                bank_name: bank_name
              }
            }
          )
        end
      end
    end
  end
end
