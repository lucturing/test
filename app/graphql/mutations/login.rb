module Mutations
  class Login < BaseMutation
    description 'Logs in a user'

    argument :app_version, String, required: false
    argument :duuid, String, required: false
    argument :email, String, required: true
    argument :global_tracking_id, String, required: false
    argument :password, String, required: true
    argument :platform, String, required: false

    field :global_tracking_id, String, null: true
    field :login_locked, Boolean, null: true
    field :needs_beta_listed, Boolean, null: true
    field :new_user, Boolean, null: true
    field :pending_invitation_token, String, null: true
    field :remaining_login_attempts, Integer, null: true
    field :requires_2fa, Boolean, null: true
    field :token, String, null: true
    field :user, Types::UserType, null: true

    field :errors, [Types::ErrorType], null: false

    def resolve(
      app_version: nil,
      email:,
      password:,
      platform: 'mobile',
      global_tracking_id: nil,
      duuid: nil
    )
      return unless email.present? && password.present?
      @app_version = app_version

      pfm_user = PfmUser.find_by(email: email.downcase)
      unless pfm_user.present? && pfm_user.valid_password?(password)
        user = pfm_user&.user
        if user.present?
          ::ActivityEvent.create(
            event: Activity::Users::LoginFailed::EVENT, user: user
          )
          user.reload
          login_locked = user.login_locked?
          remaining_login_attempts = user.remaining_login_attempts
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
                login_locked: login_locked,
                requires_2fa: false,
                remaining_login_attempts: remaining_login_attempts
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
              login_locked: false,
              requires_2fa: false,
              remaining_login_attempts: nil
            }
          )
        end
        new_user = true
        user = User.create(pfm_user: pfm_user)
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
              login_locked: true,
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
            user_id: user.id, to_merge_id: duplicate.id
          )
        end
      end

      new_device = false
      if duuid
        unless user.device_registrations.exists?(duuid: duuid)
          new_device = true

          if feature_flag_2fa_enabled? && app_version_supports_2fa?
            return(
              OpenStruct.new(
                {
                  # talk about what info we need to return, avoid exposing unecessary user info
                  user: user,
                  token: nil,
                  needs_beta_listed: false,
                  errors: [
                    error_response(
                      'login',
                      'Requires two-factor authentication.'
                    )
                  ],
                  new_user: false,
                  pending_invitation_token: nil,
                  login_locked: false,
                  requires_2fa: true,
                  remaining_login_attempts: nil
                }
              )
            )
          end
        end
      end

      new_location = false

      ::ActivityEvent.create(
        event: Activity::Users::LoginSucceeded::EVENT, user: user
      )

      {
        user: user,
        token: pfm_user.auth_token,
        needs_beta_listed: false,
        errors: [],
        global_tracking_id: user.global_tracking_id,
        new_user: new_user,
        pending_invitation_token: nil,
        new_device: new_device,
        new_location: new_location,
        login_locked: false,
        requires_2fa: false,
        remaining_login_attempts: nil
      }
    end

    private

    attr_reader :app_version

    def app_version_supports_2fa?
      required_app_version = nil # update this once we know what version of the application will support 2FA
      @app_version_supports_2fa ||=
        Users::AppVersionGate.new(
          required_version: required_app_version, user_version: app_version
        ).access_permitted?
    end

    def feature_flag_2fa_enabled?
      ENV.fetch('2FA_FEATURE_ENABLED', false) == 'true'
    end
  end
end
