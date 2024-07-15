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
    field :pending_invitation_type,
          String,
          null: true,
          description: 'The type of invitation the token is for'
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
      user = User.find_by_email(email)

      pending_invitation =
        Invitation.new_account.unclaimed.find_by(email: email.downcase) ||
          Invitation.additional.full_claim_eligible.find_by(
            email: email.downcase
          )
      unless user
        if pending_invitation
          ErrorLog.create(
            message: 'login_pending_invitation_found',
            data: {
              email: email
            },
            no_notify: true
          )
          return(
            {
              user: nil,
              token: nil,
              pending_invitation_token: pending_invitation.claim_token,
              pending_invitation_type: pending_invitation.invitation_type,
              new_user: false,
              login_unlocks_at: nil,
              requires_2fa: false,
              errors: [],
              remaining_login_attempts: nil,
              login_locked: false
            }
          )
        else
          ErrorLog.create(
            message: 'login_user_not_found',
            data: {
              email: email,
              ip: context[:ip]
            },
            no_notify: true
          )
          return(
            OpenStruct.new(
              {
                user: nil,
                token: nil,
                new_user: false,
                pending_invitation_token: nil,
                pending_invitation_type: nil,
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
      unless user.valid_password?(password)
        ErrorLog.create(
          source: user,
          message: 'login_user_bad_login',
          data: {
            email: email,
            ip: context[:ip]
          },
          no_notify: true
        )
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
              pending_invitation_type: nil,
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
        ErrorLog.create(
          source: user,
          message: 'login_user_locked',
          data: {
            email: email,
            ip: context[:ip]
          }
        )
        return(
          OpenStruct.new(
            {
              user: nil,
              token: nil,
              new_user: false,
              pending_invitation_token: nil,
              pending_invitation_type: nil,
              login_unlocks_at: user.login_unlocks_at,
              requires_2fa: false,
              errors: [
                error_response('login', 'Has been temporarily disabled')
              ],
              login_locked: user.login_locked?,
              remaining_login_attempts: user.remaining_login_attempts
            }
          )
        )
      end

      recognized_device =
        duuid.present? && user.device_registrations.exists?(duuid: duuid)

      if recognized_device || user.account_applications.empty?
        dr = user.device_registrations.find_or_create_by(duuid: duuid)
        dr.update(
          platform: os_platform || dr.platform,
          device_name: device_name || dr.device_name
        )
      else
        ErrorLog.create(
          source: user,
          message: 'login_unrecognized_device',
          data: {
            email: email,
            ip: context[:ip]
          },
          no_notify: true
        )
        return(
          OpenStruct.new(
            user: User.new(id: user.id, email: user.email),
            token: nil,
            new_user: false,
            pending_invitation_token: nil,
            pending_invitation_type: nil,
            login_unlocks_at: user.login_unlocks_at,
            requires_2fa: !recognized_device,
            errors: [],
            remaining_login_attempts: user.remaining_login_attempts,
            login_locked: user.login_locked?
          )
        )
      end

      token = referrer_token || cookies&.fetch('ZJCReferrerToken', nil)
      if token.present?
        ::Referrals::Conversion.new(token: token, user: user).record
      end

      user.reset_login_failures

      return(
        OpenStruct.new(
          user: user,
          token: user.auth_token,
          new_user: false,
          pending_invitation_token: pending_invitation&.claim_token,
          pending_invitation_type: pending_invitation&.invitation_type,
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
