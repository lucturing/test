module Vault
  module Interfaces
    module Treasury
      class Counterparty < Base
        RESOURCE = '/counterparty'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create(
          account_number:, routing_number:, account_type:, name_on_account:
        )
          ach = OpenStruct.new(ach_data)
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
      end
    end
  end
end
