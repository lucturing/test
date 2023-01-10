module Mutations
  class RecordGooglePayToken < BaseMutation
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
    argument :wallet_account_id,
             String,
             required: true,
             description: "The ID of the user's Google wallet"
    argument :device_id,
             String,
             required: true,
             description:
               "The user's Android device ID, this is a unique identifier"

    field :tokens, Types::GooglePayTokenType, null: true
    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'Any errors that have occurred'

    def resolve(
      card_id:,
      device_type:,
      provisioning_app_version:,
      wallet_account_id:,
      device_id:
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

      response =
        Vault::Client
          .new(context: card.bank_client)
          .digital_wallet_api
          .provision_google(
            id: card.tp_id,
            device_type: device_type,
            provisioning_app_version: provisioning_app_version,
            wallet_account_id: wallet_account_id,
            device_id: device_id
          )

      if response.success?
        SystemLog.create(
          creator: current_user,
          context: 'info',
          event: 'google_pay_wallet_provisioned',
          object: card,
          message: 'user initiated google wallet provisioning',
          data: {
            id: card.tp_id,
            device_type: device_type,
            provisioning_app_version: provisioning_app_version,
            wallet_account_id: wallet_account_id,
            device_id: device_id,
            response: response.data
          }
        )
        d = OpenStruct.new(response.data.push_tokenize_request_data)
        addy = OpenStruct.new(d.user_address)
        OpenStruct.new(
          tokens: {
            display_name: d.display_name,
            last_digits: d.last_digits,
            network: d.network,
            token_service_provider: d.token_service_provider,
            opaque_payment_card: d.opaque_payment_card,
            user_address: {
              name: addy.name,
              street_line_1: addy.address1,
              street_line_2: addy.address2,
              city: addy.city,
              state: addy.state,
              postal_code: addy.postal_code,
              country: addy.country,
              phone: addy.phone
            }
          },
          errors: []
        )
      else
        ErrorLog.create(
          location: "#{self.class}#resolve",
          message: 'Google Pay provisioning failed',
          data: {
            card_id: card.id,
            user_id: current_user.id,
            response_data: response.data,
            card_tp_id: card.tp_id,
            device_type: device_type,
            provisioning_app_version: provisioning_app_version,
            wallet_account_id: wallet_account_id,
            device_id: device_id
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
