module Types
  class BillPayMerchantType < BaseObject
    description 'A representation of a bill pay merchant'

    field :id, ID, null: true, description: 'The object identifier'
    def id
      @object.name
    end

    field :category,
          String,
          null: true, description: 'The category of the bill pay merchant'
    field :merchant_code,
          ID,
          null: true, description: 'The unique code of the merchant'
    field :note,
          String,
          null: true, description: 'Any attached notes about the merchant'
  end
end
