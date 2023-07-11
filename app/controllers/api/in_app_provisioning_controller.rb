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

    response =
      Vault::Client
        .new(context: card.bank_client)
        .digital_wallet_api
        .provision_apple(
          id: card.tp_id,
          device_type: params['device_type'],
          provisioning_app_version: params['provisioning_app_version'],
          certificates: params['certificates'],
          nonce: params['nonce'],
          nonce_signature: params['nonce_signature']
        )

    render status: 200,
           json: {
             card_id: response.card_id,
             activation_data: response.activation_data,
             ephemeral_public_key: response.ephemeral_public_key,
             encrypted_pass_data: response.encrypted_pass_data
           }
  end
end
