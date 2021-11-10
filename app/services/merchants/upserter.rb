module Merchants
  class Upserter
    attr_reader :merchant
    attr_reader :name, :external_id, :mcc, :address

    def initialize(name:, external_id:, mcc:, address: {})
      @merchant =
        Merchant.find_or_initialize_by(external_id: external_id, mcc: mcc)
      @name = name
      @address = OpenStruct.new(address)
      @external_id = external_id
      @mcc = mcc
    end

    def process
      return false unless name
      merchant.update(
        name: name,
        city: address.city,
        state: address.state,
        postal_code: address.postal_code,
        country: address.country
      )
      merchant
    rescue ActiveRecord::RecordNotUnique
      @merchant = Merchant.find_by(external_id: external_id, mcc: mcc)
    end
  end
end
