class Api::InAppProvisioningController < Api::BaseController
  skip_before_action :require_api_client, only: :apple

  def apple
    SystemLog.create(
      creator: current_user,
      context: 'info',
      event: 'apple_pay_wallet_provision_call',
      message: 'apple pay provisioning params',
      data: params
    )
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
          device_type: params[:device_type],
          provisioning_app_version: params[:provisioning_app_version],
          certificates: params[:certificates],
          nonce: params[:nonce],
          nonce_signature: params[:nonce_signature]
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
             activationData:
               (
                 begin
                   response.data.activation_data
                 rescue StandardError
                   nil
                 end
               ),
             ephemeralPublicKey:
               (
                 begin
                   response.data.ephemeral_public_key
                 rescue StandardError
                   nil
                 end
               ),
             encryptedPassData:
               (
                 begin
                   response.data.encrypted_pass_data
                 rescue StandardError
                   nil
                 end
               )
           }
  end
end
