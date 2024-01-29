module Astra
  module UserIntents
    class Finder
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :user, :errors

      def initialize(user:)
        @user = user
        @errors = []
      end

      def get
        if user.astra_user_intent_id.blank?
          @errors << { message: 'User intent does not exist' }
          return nil
        end

        if response&.success?
          response.data
        else
          @errors << { message: response.data.text } if response.data&.text
          return false
        end
      end

      def response
        @response ||=
          vault_client.astra_user_intent_api.get(id: user.astra_user_intent_id)
      end
    end
  end
end
