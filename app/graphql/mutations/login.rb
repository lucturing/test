module Mutations
  class Login < BaseMutation
    description 'Logs in a user'

    argument :app_version, String, required: false

    argument :duuid, String, required: false
    argument :email, String, required: true
    argument :global_tracking_id, String, required: false
    argument :password, String, required: true
    argument :platform, String, required: false
    argument :device_name, String, required: false
    argument :os_platform, String, required: false
    argument :referrer_token,
             String,
             required: false,
             description:
               'Unique token that can be used to associate this user to a referral link for attribution'

    field :global_tracking_id, String, null: true
    field :needs_beta_listed, Boolean, null: true
    field :new_user, Boolean, null: true
    field :pending_invitation_token, String, null: true
    field :token, String, null: true
    field :user, Types::UserType, null: true

    field :login_unlocks_at, GraphQL::Types::ISO8601DateTime, null: true
    field :login_locked, Boolean, null: true
    field :remaining_login_attempts, Integer, null: true
    field :requires_2fa, Boolean, null: true

    field :errors, [Types::ErrorType], null: false

    def resolve(
      app_version: nil,
      email:,
      password:,
      platform: 'mobile',
      global_tracking_id: nil,
      duuid: nil,
      referrer_token: nil,
      device_name: nil,
      os_platform: nil
    )
      return unless email.present? && password.present?
      token = referrer_token || cookies&.fetch('ZJCReferrerToken', nil)

      identity =
        Heimdall::Session.create(email: email, password: password)&.data
      user =
        User.find_by(identity_id: identity.id) || User.find_by(email: email)

      # no user found
      if !user
        ErrorLog.create(message: 'login_user_not_found', data: { email: email })
        pending_invitation = Invitation.unclaimed.find_by(email: email)
        if pending_invitation && identity&.id
          return(
            {
              user: nil,
              token: identity.auth_token,
              pending_invitation_token: pending_invitation.claim_token,
              new_user: false,
              login_unlocks_at: nil,
              requires_2fa: false,
              errors: [],
              remaining_login_attempts: nil,
              login_locked: false
            }
          )
        else
          return(
            OpenStruct.new(
              {
                user: nil,
                token: nil,
                new_user: false,
                pending_invitation_token: nil,
                login_unlocks_at: nil,
                requires_2fa: false,
                errors: [
                  error_response('password', 'Incorrect email or password')
                ],
                remaining_login_attempts: nil,
                login_locked: false
              }
            )
          )
        end
      end

      # user exists, login was bad
      if identity.error.present?
        ErrorLog.create(message: 'login_user_bad_login', data: { email: email })
        user.record_failed_login

        ::ActivityEvent.create(
          event: Activity::Users::LoginFailed::EVENT,
          user: user
        )

        error =
          if user.reload.login_locked?
            error_response('login', 'Has been temporarily disabled')
          else
            count = user.remaining_login_attempts
            error_response(
              'password',
              "Incorrect email or password. You have #{count} more #{
                'attempts'.pluralize(count)
              } before your account will be put on a 30 minute sign-in hold."
            )
          end

        return(
          OpenStruct.new(
            {
              user: nil,
              token: nil,
              new_user: false,
              pending_invitation_token: nil,
              login_unlocks_at: user.login_unlocks_at,
              requires_2fa: false,
              errors: [error],
              remaining_login_attempts: user.remaining_login_attempts,
              login_locked: user.login_locked?
            }
          )
        )
      end

      # good user, good login, but disabled b/c lockout
      if user.login_locked?
        ErrorLog.create(message: 'login_user_locked', data: { email: email })
        return(
          OpenStruct.new(
            {
              user: nil,
              token: nil,
              new_user: false,
              pending_invitation_token: nil,
              login_unlocks_at: user.login_unlocks_at,
              requires_2fa: false,
              errors: [
                error_response('login', 'Has been temporarily disabled')
              ],
              login_locked: user.login_locked?
            }
          )
        )
      end

      user.update(
        email: identity.email,
        first_name: identity.preferred_first_name,
        last_name: identity.last_name,
        phone_number: identity.phone_number,
        legal_first_name: identity.legal_first_name
      )

      # TODO - take this off of a app version gate structure. This requires
      # getting web login into compliance with providing stable DUUID
      if app_version.present?
        recognized_device =
          duuid.present? && user.device_registrations.exists?(duuid: duuid)

        if recognized_device
          dr = user.device_registrations.find_or_create_by(duuid: duuid)
          dr.update(
            platform: os_platform || dr.platform,
            device_name: device_name || dr.device_name
          )
        else
          ErrorLog.create(
            message: 'login_unrecognized_device',
            data: {
              email: email
            }
          )
          return(
            OpenStruct.new(
              user: user,
              token: nil,
              new_user: false,
              pending_invitation_token: nil,
              login_unlocks_at: user.login_unlocks_at,
              requires_2fa: !recognized_device,
              errors: [],
              remaining_login_attempts: user.remaining_login_attempts,
              login_locked: user.login_locked?
            )
          )
        end
      end

      if token.present?
        ::Referrals::Conversion.new(token: token, user: user).record
      end

      user.reset_login_failures

      return(
        OpenStruct.new(
          user: user,
          token: identity.auth_token,
          new_user: false,
          pending_invitation_token: nil,
          login_unlocks_at: user.login_unlocks_at,
          requires_2fa: false,
          errors: [],
          remaining_login_attempts: user.remaining_login_attempts,
          login_locked: user.login_locked?
        )
      )
    end
  end
end
