module Vault
  module Interfaces
    module Sardine
      class Bank < Base
        RESOURCE = '/v1/banks'

        def submit_plaid_transaction_data(params:)
          plaid_data_fields = {
            transactions: {},
            auth: {},
            balances: {},
            identity: {}
          }
          params = OpenStruct.new(plaid_data_fields.merge(params))

          client.post(
            resource: RESOURCE + '/transactions',
            data: {
              customerId: params.user_id,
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
              plaidData:
                deep_compact(
                  transactionsResponse: params.transactions,
                  authResponse: params.auth,
                  balanceResponse: params.balances,
                  identityResponse: params.identity
                ).transform_values(&:to_json),
              transactionSource: 'plaid'
            }
          )
        end
      end
    end
  end
end
