module Mutations
  class CreateUser < BaseMutation
    description 'Creates a Wasabi user and an authenticatable identity in Zeta'

    argument :email, String, required: true
    argument :password, String, required: true
    argument :global_id, String, required: false
    argument :duuid, String, required: false
    argument :platform, String, required: false
    argument :source_location, String, required: false
    argument :referrer_token,
             String,
             required: false,
             description:
               'Unique token that can be used to associate this user to a referral link for attribution'
    argument :device_name, String, required: false
    argument :os_platform, String, required: false

    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true
    field :auth_token, String, null: true

    def resolve(
      email:,
      password:,
      global_id: nil,
      duuid: nil,
      platform: 'mobile',
      source_location: nil,
      referrer_token: nil,
      device_name: nil,
      os_platform: nil
    )

      OpenStruct.new(
        user: nil,
        errors: [error_response('email',
                                'Zeta is not opening new accounts at this time. See https://www.askzeta.com for details.')],
        auth_token: nil
      )

      # AnalyticsEvent.create(
      #   name: 'mutation-create_user',
      #   data: {
      #     email: email,
      #     os_platform: os_platform
      #   }
      # )
      # email_validator = Users::EmailValidator.new(email)
      # if email_validator.invalid?
      #   return(
      #     OpenStruct.new(
      #       user: nil,
      #       errors: [error_response('email', email_validator.error_message)],
      #       auth_token: nil
      #     )
      #   )
      # end

      # password_validator = Users::PasswordValidator.new(password)
      # if password_validator.invalid?
      #   return(
      #     OpenStruct.new(
      #       user: nil,
      #       errors: [
      #         error_response('password', password_validator.error_message)
      #       ],
      #       auth_token: nil
      #     )
      #   )
      # end

      # identity =
      #   Heimdall::User.create(data: { email: email, password: password })&.data
      # if !identity&.id
      #   return(
      #     OpenStruct.new(
      #       user: nil,
      #       errors: [
      #         error_response(
      #           'email',
      #           'A user with that email already exists. Please login instead.'
      #         )
      #       ],
      #       auth_token: nil
      #     )
      #   )
      # end

      # user = User.create(identity_id: identity.id, email: identity.email)

      # if !user.persisted?
      #   return(
      #     OpenStruct.new(user: nil, errors: model_errors(user), auth_token: nil)
      #   )
      # end

      # if duuid.present?
      #   dr = user.device_registrations.find_or_create_by(duuid: duuid)

      #   dr.update(
      #     platform: os_platform || dr.platform,
      #     device_name: device_name || dr.device_name
      #   )
      # end

      # user.cache_auth_token(identity.auth_token)

      # AnalyticsEvent.create(
      #   user: user,
      #   name: 'sign-up',
      #   data: {
      #     user_type: 'primary',
      #     path: 'primary'
      #   },
      #   source: 'ruby',
      #   target: 'mixpanel'
      # )

      # if referrer_token.present?
      #   ::Referrals::Conversion.new(token: referrer_token, user: user).record
      # end

      # OpenStruct.new(user: user, errors: [], auth_token: user.auth_token)
    end
  end
end
