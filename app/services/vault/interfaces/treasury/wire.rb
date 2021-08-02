module Vault
  module Interfaces
    module Treasury
      class Wire < Base
        RESOURCE = '/wire'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def all
          client.get(resource: RESOURCE)
        end

        def create(account_id:, amount_in_cents:, counterparty_id:)
          client.post(
            resource: RESOURCE,
            data: {
              account_id: account_id,
              amount: (amount_in_cents.to_f / 100).to_s,
              counterparty_id: counterparty_id
            }
          )
        end

        def cancel(id:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: {
              status: 'canceled'
            }
          )
        end
      end
    end
  end
end
