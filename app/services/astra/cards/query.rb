module Astra
  module Cards
    class Query
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :user, :errors, :response

      def initialize(user:)
        @user = user
        @errors = []
      end

      def all
        @response =
          vault_client.astra_cards_api.all(
            access_token: user.astra_access_token
          )
        response.data&.cards
      end
    end
  end
end
