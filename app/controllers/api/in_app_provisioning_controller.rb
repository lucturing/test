class Api::InAppProvisioningController < Api::BaseController
  skip_before_action :require_api_client, only: :apple

  def apple
    unless params[:id]
      return render status: 404, json: { error: 'id must be present and valid' }
    end

    card = current_user.cards.find_by(id: params[:id])
    unless card
      return render status: 404, json: { error: 'id must be present and valid' }
    end

    SystemLog.create(
      creator: current_user,
      context: 'info',
      event: 'apple_pay_wallet_provision_call',
      source: card,
      message: 'apple pay provisioning params',
      data: params
    )

    response =
      Vault::Client
        .new(context: card.bank_client)
        .digital_wallet_api
        .provision_apple(
          id: card.tp_id,
          device_type: params[:device_type],
          provisioning_app_version: params[:provisioning_app_version],
          certificates: params[:certificates].map { |c| CGI.unescape(c) },
          nonce: CGI.unescape(params[:nonce]),
          nonce_signature: CGI.unescape(params[:nonce_signature])
        )

    SystemLog.create(
      creator: current_user,
      context: 'info',
      event: 'apple_pay_wallet_provision_response',
      source: card,
      message: 'apple pay provisioning response',
      data: response.to_h
    )
    render status: 200,
           json: {
             cardId: response.card_id,
             activationData: response.activation_data,
             ephemeralPublicKey: response.ephemeral_public_key,
             encryptedPassData: response.encrypted_pass_data
           }
  end
end
