module Astra
  module UserIntents
    class Updater
      include Astra::Vaultable
      include Astra::Authorizable

      APPROVED_KEY = 'approved'
      PENDING_KEY = 'pending'
      CONVERTED_KEY = 'converted_to_user'

      attr_reader :user, :errors

      def initialize(user:)
        @user = user
        @errors = []
      end

      def process
        if response&.success?
          d = response.data
          user.update(
            astra_user_intent_status: d.status,
            astra_id: d.user_id,
            astra_rejection_reasons: d.rejection_reasons || []
          )
        else
          @errors << { message: response.data.text } if response.data.text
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
