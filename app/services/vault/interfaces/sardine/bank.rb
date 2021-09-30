module Vault
  module Interfaces
    module Sardine
      class Customer < Base
        RESOURCE = '/v1/banks'

        def submit_plaid_transaction_data(params:)
          params = OpenStruct.new(params)

          client.post(
            resource: RESOURCE,
            data: {
              sessionKey: params.session_key,
              bank: {
                accountNumber: params.account_number,
                routingNumber: params.routing_number,
                accountType: params.account_type,
                balanceCurrencyCode: params.balance_currency_code,
                id: params.id,
                idSource: 'plaid'
              },
              transactions: params.transactions,
              transactionSource: 'plaid'
              }
            }
          )
        end
      end
    end
  end
end



# {
#   "sessionKey": "123",
#   "bank": {
#     "accountNumber": "3520000000",
#     "routingNumber": "121000000",
#     "accountType": "checking",
#     "balanceCurrencyCode": "USD",
#     "id": "Ab58VLYDqyC1234567abc",
#     "idSource": "plaid"
#   },
#   "transactions": "{  "accounts": [    {      "account_id": "Ab58VLYDqyC1234567abc",      "balances": {        "available": 110,        "current": 110,        "iso_currency_code": "USD",        "limit": null,        "unofficial_currency_code": null      },      "mask": "0000",      "name": "Plaid Checking",      "official_name": "Plaid Gold Standard 0% Interest Checking",      "subtype": "checking",      "type": "depository"    }  ],  "transactions": [    {      \"account_id\": \"Ab58VLYDqyC1234567abc\",      \"amount\": 2307.21,      \"iso_currency_code\": \"USD\",      \"unofficial_currency_code\": null,      \"category\": [        \"Shops\",        \"Computers and Electronics\"      ],      \"category_id\": \"19013000\",      \"check_number\": null,      \"date\": \"2017-01-29\",      \"datetime\": null,      \"authorized_date\": \"2017-01-27\",      \"authorized_datetime\": null,      \"location\": {        \"address\": \"300 Post St\",        \"city\": \"San Francisco\",        \"region\": \"CA\",        \"postal_code\": \"94108\",        \"country\": \"US\",        \"lat\": 40.740352,        \"lon\": -74.001761,        \"store_number\": \"1235\"      },      \"name\": \"Apple Store\",      \"merchant_name\": \"Apple\",      \"payment_meta\": {        \"by_order_of\": null,        \"payee\": null,        \"payer\": null,        \"payment_method\": null,        \"payment_processor\": null,        \"ppd_id\": null,        \"reason\": null,        \"reference_number\": null      },      \"payment_channel\": \"in store\",      \"pending\": false,      \"pending_transaction_id\": null,      \"account_owner\": null,      \"transaction_id\": \"lPNjeW1nR6CDn5okmGQ6hEpMo4lLNoSrzqDje\",      \"transaction_code\": null,      \"transaction_type\": \"place\"    }  ],  \"item\": {    \"available_products\": [      \"balance\",      \"identity\",      \"investments\"    ],    \"billed_products\": [      \"assets\",      \"auth\",      \"liabilities\",      \"transactions\"    ],    \"consent_expiration_time\": null,    \"error\": null,    \"institution_id\": \"ins_3\",    \"item_id\": \"eVBnVMp7zdTJLkRNr33Rs6zr7KNJqBFL9DrE6\",    \"update_type\": \"background\",    \"webhook\": \"https://www.genericwebhookurl.com/webhook\"  },  \"total_transactions\": 1,  \"request_id\": \"45QSn\"}",
#   "transactionSource": "plaid"
# }
