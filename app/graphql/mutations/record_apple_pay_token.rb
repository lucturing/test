module Mutations
  class RecordApplePayToken < BaseMutation
    description 'Takes in arguments from Apple and issues a Digial Wallet Token'

    argument :card_id,
             ID,
             required: true,
             description: 'The Zeta ID of the card being provisioned'
    argument :device_type,
             String,
             required: true,
             description: 'One of mobile_phone, watch or tablet'
    argument :provisioning_app_version,
             String,
             required: true,
             description: 'Version of the application making the request'
    argument :certificates,
             [String],
             required: true,
             description: 'Leaf and sub-CA certs provided by Apple'
    argument :nonce,
             String,
             required: true,
             description: 'The one-time use none provided by Apple'
    argument :nonce_signature,
             String,
             required: true,
             description: 'Apple-provided signature for the nonce'

    field :tokens, Types::ApplePayTokenType, null: true
    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'Any errors that have occurred'

    def resolve(
      card_id:,
      device_type:,
      provisioning_app_version:,
      certificates:,
      nonce:,
      nonce_signature:
    )
      unless current_user
        return(
          OpenStruct.new(
            tokens: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      card = current_user.cards.find_by(id: card_id)

      unless card
        return(
          OpenStruct.new(
            tokens: nil,
            errors: [error_response('card_id', 'That card could not be found')]
          )
        )
      end
      ErrorLog.create(
        location: "#{self.class}#resolve",
        message: 'Apple Pay Called',
        data: {
          card_id: card.id,
          user_id: current_user.id,
          device_type: device_type,
          provisioning_app_version: provisioning_app_version,
          certificates: certificates,
          nonce: nonce,
          nonce_signature: nonce_signature
        }
      )

      response =
        Vault::Client
          .new(context: card.bank_client)
          .digital_wallet_api
          .provision_apple(
            id: card.tp_id,
            device_type: device_type,
            provisioning_app_version: provisioning_app_version,
            certificates: certificates,
            nonce: nonce,
            nonce_signature: nonce_signature
          )
      SystemLog.create(
        creator: current_user,
        context: 'info',
        event: 'apple_pay_wallet_provisioned',
        source: card,
        message: 'apple pay provisioning response',
        data: response
      )
      if response.success?
        SystemLog.create(
          creator: current_user,
          context: 'info',
          event: 'apple_pay_wallet_provisioned',
          source: card,
          message: 'user initiated apple wallet provisioning',
          data: {
            id: card.tp_id,
            device_type: device_type,
            provisioning_app_version: provisioning_app_version,
            certificates: certificates,
            nonce: nonce,
            nonce_signature: nonce_signature
          }
        )

        OpenStruct.new(tokens: OpenStruct.new(response.data), errors: [])
      else
        ErrorLog.create(
          location: "#{self.class}#resolve",
          message: 'Apple Pay provisioning failed',
          data: {
            card_id: card.id,
            user_id: current_user.id,
            response_data: response.data
          }
        )

        OpenStruct.new(
          tokens: nil,
          errors: [error_response('card_id', 'An unexpected error occurred')]
        )
      end
    end
  end
end
