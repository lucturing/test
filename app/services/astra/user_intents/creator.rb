module Astra
  module UserIntents
    class Creator
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :user, :errors

      def initialize(user: nil)
        @user = user
        @errors = []
      end

      def process
        return unless user.persisted?

        if user.astra_user_intent_id.present?
          @errors << { message: 'User intent already exists' }
          return
        end

        if response&.success?
          user.update(astra_user_intent_id: response.data.id)
          # @anna
          # run the updater to call the user intent object to get a user id
          # when we get a user id, call the Vault::interfaces::Astra::Identity.get_token to get an authorization token.
          # with that token, call the Astra::Users::Authorizer
        else
          @errors << { message: response.data.text } if response.data.text
          return false
        end
      end

      def user_intent_params
        {
          'email': user.email,
          'phone': "+1#{user.phone_number}",
          'first_name': user.first_name,
          'last_name': user.last_name,
          'address1': user.profile.street_address_1,
          'city': user.profile.city,
          'state': user.profile.state,
          'postal_code': user.profile.zipcode,
          'date_of_birth': user.profile.date_of_birth.iso8601,
          'ssn': user.profile.ssn_last_4,
          'ip_address': user.last_ip
        }
      end

      def response
        @response ||=
          vault_client.astra_user_intent_api.create(params: user_intent_params)
      end
    end
  end
end
