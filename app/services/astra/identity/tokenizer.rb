module Astra
  module UserIntents
    class Tokenizer
      include Astra::Vaultable

      attr_reader :user, :errors

      def initialize(user:)
        @user = user
        @errors = errors
      end

      def token
        token_response.data&.token
      end

      def token_response
        @token_response ||=
          vault_client.astra_identity_api.get_token(params: token_params)
      end

      def token_params
        base = {
          provider: 'zeta',
          provider_data: {
            customer_id: "zeta_#{user.id}"
          }
        }

        if user.astra_id
          base[:user_id] = user.astra_id
        elsif user.astra_user_intent_id
          base[:user_intent_id] = user.astra_user_intent_id
        end
        base
      end
    end
  end
end
