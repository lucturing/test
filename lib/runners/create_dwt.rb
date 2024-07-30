def create_dwt(card_id)
  card = Card.find_by(id: card_id)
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
  sleep 0.5
  card.reload.digital_wallet_tokens.reload.where(
    status: DigitalWalletToken::REQUESTED
  ).map do |dwt|
    DigitalWallet::StatusUpdater.new(
      digital_wallet_token: dwt,
      new_status: DigitalWalletToken::ACTIVE
    ).process
    dwt.update(
      device_name: dwt.device_name || "#{Faker::Device.model_name} (#{Faker::Artist.name})"
    )
  end
end
