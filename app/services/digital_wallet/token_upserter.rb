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
        card: card,
        fulfillment: tp_data['fulfillment'],
        status: tp_data['status'],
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
