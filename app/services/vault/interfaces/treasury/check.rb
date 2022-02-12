module Vault
  module Interfaces
    module Treasury
      class Check < Base
        RESOURCE = '/check'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create(params:, idempotency_key:)
          params = OpenStruct.new(params)
          client.post(
            resource: RESOURCE,
            data: {
              account_id: params.account_id,
              amount: params.amount,
              recipient: {
                name: params.recipient[:name],
                address: params.recipient[:address]
              },
              memo: params.memo,
              message: params.message
            },
            idempotency_key: idempotency_key
          )
        end

        # TODO: Implement once TP supports check stopping
        # def cancel(id:)
        #   client.patch(
        #     resource: "#{RESOURCE}/#{id}",
        #     data: {
        #       status: Transfer::CANCELED_STATUS
        #     }
        #   )
        # end
      end
    end
  end
end
