module Resolvers
  class BillMerchantSearch < BaseResolver
    argument :name,
             String,
             required: true,
             description: 'The name to be searched (required)'
    argument :bill_account_number,
             String,
             required: false,
             description: "The bill payer's account number with the merchant"
    argument :zipcode,
             String,
             required: false,
             description:
               'The zipcode of where the merchant bills the bill payer'
    argument :account_id,
             ID,
             required: false,
             description: 'The account the bill merchant will be connected to'

    type [Types::BillPayMerchantType], null: true

    def resolve(name:, bill_account_number: nil, zipcode: nil, account_id: nil)
      return [] unless current_user
      account = ::Account.find_by(id: account_id)
      client =
        Vault::Client.new(
          context: account&.bank_client || Vault::Client::TP_MISER_KEY
        )
      response =
        client
          .merchant_api
          .search(
            name: name,
            bill_account_number: bill_account_number,
            zipcode: zipcode
          )
          .data

      response.data&.map { |m| OpenStruct.new(m) } || []
    end
  end
end
