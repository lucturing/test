module Cards
  class SyncCardProducts
    attr_reader :bank_client

    def initialize(bank_client:)
      @bank_client = bank_client
    end

    def process
      return false unless upstream_data.data

      upstream_data.data.map do |data|
        next unless data['id']
        next if CardProduct.exists?(external_id: data['id'])

        CardProduct.create(
          external_id: data['id'],
          card_back_image_file_id: data['card_back_image_file_id'],
          card_front_image_file_id: data['card_front_image_file_id'],
          status: data['status'],
          modality: data['type'],
          bank_client: bank_client
        )
      end
    end

    def upstream_data
      Vault::Client.new(context: bank_client).card_product_api.all&.data ||
        OpenStruct.new(data: [])
    end
  end
end
