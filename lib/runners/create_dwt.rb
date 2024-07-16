CARD_ID = '???'
card = Card.find_by(id: CARD_ID)
tp_api = Vault::Client.new.treasury_adapter
# Create a Digital Wallet Token
tp_api.post(
  resource: '/simulation',
  data: {
    type: 'digital_wallet_token.provisioning',
    simulation: {
      card_id: card.tp_id,
      fulfillment: { status: 'provisioned' },
      token_service_provider: {
        token_requestor_name: 'APPLE_PAY',
        token_requestor_id: '50110030273'
      }
    }
  }
)
Cards::SyncDigitalWalletTokens.new(card:).process
dwt = card.reload.digital_wallet_tokens.where(
  status: DigitalWalletToken::REQUESTED
).first
dwt.update(
  status: DigitalWalletToken::ACTIVE,
  device_name: "#{Faker::Device.model_name} (#{Faker::Artist.name})"
)
