module Vault
  module Interfaces
    module Treasury
      class Merchant < Base
        RESOURCE = '/billpay/merchant'

        def search(name:, bill_account_number: nil, zipcode: nil)
          resource = RESOURCE + "?name=#{name}"

          if bill_account_number
            resource += "&bill_account_number=#{bill_account_number}"
          end

          resource += "&postal_code=#{zipcode}" if zipcode

          client.get(resource: resource)
        end
      end
    end
  end
end
