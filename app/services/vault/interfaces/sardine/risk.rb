module Vault
  module Interfaces
    module Sardine
      class Risk < Base
        RESOURCE = '/v1/banks/nsfScores'

        def get(params:)
          params = OpenStruct.new(params)

          client.post(
            resource: RESOURCE,
            data: {
              sessionKey: params.session_key,
              userIdHash: params.user_id.to_s,
              'bank': {
                'accountNumber': params.account_number,
                'routingNumber': params.routing_number,
                'accountType': params.account_type,
                'transferType': params.transfer_type,
                'id': params.account_external_id,
                'idSource': params.account_external_id_source
              },
              'amount': params.transfer_amount,
              'currencyCode': 'USD',
              'achExecutionTime': params.transfer_created_at.strftime('%Q')
            }
          )
          # Expected response
          # {
          #   "sessionKey": "5f06c08e-0793-11eb-adc1-0242ac120002",
          #   "bank": {
          #     "nsfScore": 80,
          #     "predictedBalance": 1000,
          #     "reasonCodes": [
          #       "UPT"
          #     ]
          #   }
          # }
        end
      end
    end
  end
end
