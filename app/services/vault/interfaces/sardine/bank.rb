module Vault
  module Interfaces
    module Sardine
      class Bank < Base
        RESOURCE = '/v1/banks'

        def submit_plaid_transaction_data(params:)
          params = OpenStruct.new(params)

          client.post(
            resource: RESOURCE + '/transactions',
            data: {
              sessionKey: params.session_key,
              bank: {
                accountNumber: params.account_number,
                routingNumber: params.routing_number,
                accountType: params.account_type,
                balanceCurrencyCode: params.balance_currency_code,
                balance: params.balance,
                id: params.id,
                idSource: 'plaid'
              },
              transactions: { transactions: params.transactions }.to_json,
              transactionSource: 'plaid'
            }
          )
        end
      end
    end
  end
end
