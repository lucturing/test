module Mutations
  class Login < BaseMutation
    description 'Logs in a user'

    argument :app_version, String, required: false

    # TODO: Make duuid required once we stop supporting old app versions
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
      @app_version = app_version

      pfm_user = PfmUser.find_by(email: email.downcase)

      unless pfm_user.present? && pfm_user.valid_password?(password)
        user = pfm_user&.user
        if user.present?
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
                needs_beta_listed: false,
                errors: [error],
                new_user: false,
                pending_invitation_token: nil,
                login_unlocks_at: user.login_unlocks_at,
                login_locked: user.login_locked?,
                requires_2fa: false,
                remaining_login_attempts: user.remaining_login_attempts
              }
            )
          )
        else
          return(
            OpenStruct.new(
              {
                user: nil,
                token: nil,
                needs_beta_listed: false,
                errors: [
                  error_response('password', 'Incorrect email or password')
                ],
                new_user: false,
                pending_invitation_token: nil,
                login_unlocks_at: nil,
                login_locked: false,
                requires_2fa: false,
                remaining_login_attempts: nil
              }
            )
          )
        end
      end

      new_user = false
      user = pfm_user.user

      if !user
        pending_invitation = Invitation.unclaimed.find_by(email: email)
        if pending_invitation
          return(
            {
              user: nil,
              token: pfm_user.auth_token,
              needs_beta_listed: false,
              errors: [],
              pending_invitation_token: pending_invitation.claim_token,
              new_user: false,
              login_unlocks_at: nil,
              login_locked: nil,
              requires_2fa: false,
              remaining_login_attempts: nil
            }
          )
        elsif waitlist_enabled && !email.include?('@askzeta.com')
          return(
            {
              user: nil,
              token: nil,
              needs_beta_listed: true,
              errors: [],
              pending_invitation_token: nil,
              new_user: false,
              login_unlocks_at: nil,
              login_locked: nil,
              requires_2fa: false,
              remaining_login_attempts: nil
            }
          )
        else
          new_user = true
          user = User.create(pfm_user: pfm_user)
        end
      end

      if app_version_supports_2fa? && feature_flag_2fa_enabled? &&
           user.login_locked?
        return(
          OpenStruct.new(
            {
              user: nil,
              token: nil,
              needs_beta_listed: false,
              errors: [
                error_response('login', 'Has been temporarily disabled')
              ],
              new_user: false,
              pending_invitation_token: nil,
              login_unlocks_at: user.login_unlocks_at,
              login_locked: user.login_locked?,
              requires_2fa: false,
              remaining_login_attempts: 0
            }
          )
        )
      end

      if user.reload.reportable_identity.nil?
        user.track_event(event: 'user-created', event_at: user.created_at)
        user.reload
      end
      if global_tracking_id
        duplicate = PfmIdentity.find_by(global_id: global_tracking_id)
        if duplicate && duplicate.id != user.reportable_identity.id
          Reportable::MergeIdentitiesJob.perform_later(
            user_id: user.id,
            to_merge_id: duplicate.id
          )
        end
      end

      recognized_device =
        duuid.present? && user.device_registrations.exists?(duuid: duuid)

      unless recognized_device
        if feature_flag_2fa_enabled? && app_version_supports_2fa?
          return(
            OpenStruct.new(
              {
                user: ::Users::NullUser.new(user.id),
                token: nil,
                needs_beta_listed: false,
                errors: [],
                new_user: false,
                pending_invitation_token: nil,
                login_unlocks_at: user.login_unlocks_at,
                login_locked: user.login_locked?,
                requires_2fa: true,
                remaining_login_attempts: nil
              }
            )
          )
        else
          if duuid.present?
            dr = user.device_registrations.find_or_create_by(duuid: duuid)

            dr.update(
              platform: os_platform || dr.platform,
              device_name: device_name || dr.device_name
            )
          end
        end
      end

      new_location = false

      ::ActivityEvent.create(
        event: Activity::Users::LoginSucceeded::EVENT,
        user: user
      )
      if token.present?
        ::Referrals::Conversion.new(token: token, user: user).record
      end

      {
        user: user,
        token: pfm_user.auth_token,
        needs_beta_listed: false,
        errors: [],
        global_tracking_id: user.global_tracking_id,
        new_user: new_user,
        pending_invitation_token: nil,
        new_device: !recognized_device,
        new_location: new_location,
        login_unlocks_at: user.login_unlocks_at,
        login_locked: user.login_locked?,
        requires_2fa: false,
        remaining_login_attempts: nil
      }
    end

    private

    attr_reader :app_version

    def app_version_supports_2fa?
      # update this once we know what version of the application will support 2FA
      required_app_version = ENV.fetch('2FA_MINIMUM_APP_VERSION', nil)
      @app_version_supports_2fa ||=
        Users::AppVersionGate.new(
          required_version: required_app_version,
          user_version: app_version
        ).access_permitted?
    end

    def feature_flag_2fa_enabled?
      ENV.fetch('2FA_FEATURE_ENABLED', false) == 'true'
    end
  end
end
