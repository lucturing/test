module Vault
  module Interfaces
    module Sardine
      class Risk < Base
        RESOURCE = '/v1/issuing/risks'

        def submit_transaction_data(params:)
          params = OpenStruct.new(params)

          client.post(
            resource: RESOURCE,
            data: {
              sessionKey: params.session_key,
              customerId: params.user_id.to_s,
              cardId: params.card_id.to_s,
              transaction: {
                id: params.transaction_id,
                amount: params.amount,
                currencyCode: 'USD',
                merchant: {
                  id: params.merchant_id,
                  mcc: params.merchant_category_code,
                  name: params.merchant_name
                }
              }
            }
          )
        end
      end
    end
  end
end
