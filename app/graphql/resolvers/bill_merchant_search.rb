module Resolvers
  class BillMerchantSearch < BaseResolver
    argument :name,
             String,
             required: true, description: 'The name to be searched (required)'
    argument :bill_account_number,
             String,
             required: false,
             description: "The bill payer's account number with the merchant"
    argument :zipcode,
             String,
             required: false,
             description:
               'The zipcode of where the merchant bills the bill payer'

    type [Types::BillPayMerchantType], null: true

    def resolve(name:, bill_account_number: nil, zipcode: nil)
      return [] unless current_user
      response =
        Treasury::Merchant.new.search(
          name: name, bill_account_number: bill_account_number, zipcode: zipcode
        ).data

      response.data&.map { |m| OpenStruct.new(m) } || []
    end
  end
end
