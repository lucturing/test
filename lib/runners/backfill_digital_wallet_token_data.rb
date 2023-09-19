card_ids_to_backfill =
  CardEvent.where(message_type: 'token-activation-request').pluck(:card_id).uniq
cards = Card.active.where(id: card_ids_to_backfill)
cards.find_each do |card|
  Cards::SyncDigitalWalletTokensJob.perform_later(card_id: card.id)
end

# Updating existing
@errors = []
DigitalWalletToken.find_each do |token|
  tp_data = token.tp_data.data

  if tp_data['error']
    @errors << [token.id, tp_data.error]
    next
  end

  card = token.card
  token.update(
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
    pan_reference_id: tp_data.dig('token_service_provider', 'pan_reference_id'),
    status: tp_data['status'],
    token_pan_last4: tp_data.dig('token_service_provider', 'token_pan_last4'),
    token_reference_id:
      tp_data.dig('token_service_provider', 'token_reference_id'),
    token_requestor_id:
      tp_data.dig('token_service_provider', 'token_requestor_id'),
    token_requestor_name:
      tp_data.dig('token_service_provider', 'token_requestor_name')
  )
rescue StandardError => e
  @errors << [token.id, e.message]
end
puts @errors
