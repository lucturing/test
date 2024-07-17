module Vault
  module Interfaces
    module Treasury
      class DigitalWallet < Base
        def get_tokens(card_id:)
          client.get(resource: "/digital_wallet_token?card_id=#{card_id}")
        end

        def get_token(id:)
          client.get(resource: "/digital_wallet_token/#{id}")
        end

        def update_token(id:, status:)
          client.patch(
            resource: "/digital_wallet_token/#{id}",
            data: { 'status' => status }
          )
        end

        def provision_apple(
          id:,
          device_type:,
          provisioning_app_version:,
          certificates:,
          nonce:,
          nonce_signature:
        )
          client.post(
            resource: "/card/#{id}/digital_wallet_token/apple_pay",
            data: {
              'card_id' => id,
              'device_type' => device_type,
              'provisioning_app_version' => provisioning_app_version,
              'certificates' => certificates,
              'nonce' => nonce,
              'nonce_signature' => nonce_signature
            }
          )
        end

        def provision_google(
          id:,
          device_type:,
          provisioning_app_version:,
          wallet_account_id:,
          device_id:
        )
          client.post(
            resource: "/card/#{id}/digital_wallet_token/google_pay",
            data: {
              'card_id' => id,
              'device_type' => device_type,
              'provisioning_app_version' => provisioning_app_version,
              'wallet_account_id' => wallet_account_id,
              'device_id' => device_id
            }
          )
        end
      end
    end
  end
end
