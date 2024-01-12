module Astra
  module UserIntents
    class Creator < Base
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

#     cprint("Step 3: Collect Authorization")

#     # Same number as in user intent, but format is: 1234567890
#     user_phone_number = user_intent_param["phone"][2:]

#     # Send user to the `Collect Authorization` flow.
#     # This URL can also be generated via: https://dashboard-sandbox.astra.finance/sdk-generator
#     collect_authorization_url = f"https://app-sandbox.astra.finance/login/oauth/authorize?client_id={client_id}&redirect_uri={redirect_uri}&response_type=code&user_intent_id={user_intent_id}&phone={user_phone_number}&phone_read_only=true"

#     cprint(f"Navigate to the following URL and authorize to generate an authorization_code: {collect_authorization_url}")
#     cprint(f"Upon successful authorization you will be redirected to your redirect_uri, which will contain the authorization_code as a query parameter.")
#     try:
#         browser = webbrowser.get()
#         browser.open_new(collect_authorization_url)
#     except:
#         cprint("Error opening browser, please proceed manually.")

#     # Collect Authorization flow, if successful, will result in an authorization_code on the client side.
#     authorization_code = ""

#     successful_auth = False

#     while not successful_auth:
#         authorization_code = input("Paste authorization_code here: ")
#         if len(authorization_code) < 1:
#             print("Please enter a valid authorization_code")
#         else:
#             auth_json = authorize_user(authorization_code)
#             if auth_json is not None:
#                 cprint("Successful authorization!")
#                 cprint(auth_json)
#                 successful_auth = True
#             else:
#                 cprint("Please enter a valid authorization_code.")

# main()
