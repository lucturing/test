module DigitalWallet
  class TokenUpserter
    attr_reader :tp_data, :card

    def initialize(tp_data:, card:)
      @tp_data = tp_data
      @card = card
    end

    def process
      token_record =
        DigitalWalletToken.find_or_initialize_by(external_id: tp_data['id'])
      token_record.update(
        api_response: tp_data,
        card: card,
        device_id: tp_data.dig('device', 'device_id'),
        device_location: tp_data.dig('device', 'location'),
        device_name: tp_data.dig('device', 'name'),
        device_type: tp_data.dig('device', 'type'),
        external_created_at: tp_data['created_at'],
        external_updated_at: tp_data['updated_at'],
        fulfillment: tp_data['fulfillment'],
        network: tp_data.dig('token_service_provider', 'network'),
        pan_reference_id:
          tp_data.dig('token_service_provider', 'pan_reference_id'),
        status: tp_data['status'],
        token_pan_last4:
          tp_data.dig('token_service_provider', 'token_pan_last4'),
        token_reference_id:
          tp_data.dig('token_service_provider', 'token_reference_id'),
        token_requestor_id:
          tp_data.dig('token_service_provider', 'token_requestor_id'),
        token_requestor_name:
          tp_data.dig('token_service_provider', 'token_requestor_name')
      )
    rescue ActiveRecord::RecordNotUnique
      token_record = DigitalWalletToken.find_by(external_id: tp_data['id'])
      token_record.update(
        card: card,
        fulfillment: tp_data['fulfillment'],
        status: tp_data['status'],
        token_requestor_id:
          tp_data.dig('token_service_provider', 'token_requestor_id'),
        token_requestor_name:
          tp_data.dig('token_service_provider', 'token_requestor_name')
      )
    end
  end
end
