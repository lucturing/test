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
      errors = []

      # errors << error_response('user', 'cannot be currently signed in') if current_user
      errors << error_response('email', 'must be present') unless email.present?
      unless password.present?
        errors << error_response('password', 'must be present')
      end

      if email.include?('@qq.com')
        errors << error_response('email', 'Is disallowed from Zeta')
      end

      if waitlist_enabled && !email.include?('@askzeta.com')
        errors <<
          error_response(
            'email',
            'Sorry, Zeta Joint Cards is currently invite only'
          )
      end

      # stop initial validation of email existence here as a protection mechanism to keep from errors
      if errors.present?
        return OpenStruct.new(user: nil, errors: errors, auth_token: nil)
      end
      if PfmUser.exists?(email: email)
        errors << error_response('email', 'is already taken')
      end
      if errors.present?
        return OpenStruct.new(user: nil, errors: errors, auth_token: nil)
      end
      existing_pfm = true
      pfm_user = PfmUser.find_by(email: email)

      if !pfm_user
        pfm_user = PfmUser.new(email: email, password: password)
        existing_pfm = false
      end

      unless pfm_user.sourced_from_specify.present?
        pfm_user.sourced_from_specify = source_location
      end

      begin
        pfm_user.save
      rescue ActiveRecord::RecordNotUnique
        return(
          OpenStruct.new(
            user: nil,
            errors:
              error_response(
                'email',
                'A user with that email already exists. Please login instead.'
              ),
            auth_token: nil
          )
        )
      end

      if pfm_user.save
        user = User.create(pfm_user_id: pfm_user.id, temp_email: pfm_user.email)
        identity = PfmIdentity.find_by(global_id: global_id)
        if duuid.present?
          dr = user.device_registrations.find_or_create_by(duuid: duuid)

          device_registration_updates = {}

          device_registration_updates[:platform] =
            os_platform.strip if os_platform.present?

          if device_name.present?
            device_registration_updates[:device_name] = device_name.strip
          end

          if device_registration_updates.keys.size > 0
            dr.update(device_registration_updates)
          end
        end

        if identity && !identity.source_id.present?
          identity.update(source: pfm_user)
        end
        AnalyticsEvent.create(
          user: user,
          pfm_identity: user.reportable_identity,
          name: 'sign-up',
          data: {
            pfm_user: existing_pfm,
            user_type: 'primary',
            path: 'primary'
          },
          source: 'ruby',
          target: 'mixpanel'
        )
        notif_msg =
          "[Joint Cards - #{ENV['SERVER_ENV']} - #{platform} - Primary]\n"
        notif_msg += "#{user.first_name} (#{user.email})\n"
        notif_msg += "Source: none\n"
        notif_msg += 'Notes: none'

        SlackNotifier.send(notif_msg, user_activity: true)

        if referrer_token.present?
          ::Referrals::Conversion.new(token: referrer_token, user: user).record
        end

        OpenStruct.new(user: user, errors: [], auth_token: pfm_user.auth_token)
      else
        OpenStruct.new(
          user: nil,
          errors: model_errors(pfm_user),
          auth_token: nil
        )
      end
    end
  end
end
