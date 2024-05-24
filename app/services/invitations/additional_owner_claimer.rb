module Invitations
  class AdditionalOwnerClaimer
    attr_reader :invitation,
                :user,
                :errors,
                :verification_code,
                :identity,
                :duuid,
                :request_ip,
                :device_name,
                :os_platform,
                :temp_pass

    delegate :email, :phone_number, :sender, to: :invitation

    def initialize(
      invitation:,
      user:,
      verification_code: nil,
      duuid: nil,
      request_ip: nil,
      os_platform: nil,
      device_name: nil
    )
      @invitation = invitation
      @user =
        user || invitation.existing_user ||
          User.new(email: invitation.email.downcase)
      @needs_temp_pass = !@user.persisted?
      @verification_code = verification_code
      @duuid = duuid
      @request_ip = request_ip
      @os_platform = os_platform
      @device_name = device_name
      @errors = []
    end

    # dont return auth token for existing users - force them to login after.
    def auth_token
      if @needs_temp_pass
        identity&.auth_token ? identity&.auth_token : user.auth_token
      else
        nil
      end
    end

    def process
      validate_invitation
      return false if errors.present?

      unless user.persisted?
        upsert_identity
        return false if errors.present?
      end

      invitation.update(
        claim_started_at: Time.current,
        claimed_at: Time.current,
        claimed_user_id: user.id,
        existing_user_id: invitation.existing_user_id || user.id
      )

      record_device_token
      AnalyticsEvent.create(
        user: user,
        name: 'additional-owner-invitation-claim-started',
        data: {
          invitation_id: invitation.id,
          user_id: user.id,
          os_platform: os_platform,
          device_name: device_name,
          duuid: duuid,
          request_ip: request_ip
        }
      )
    end

    def record_device_token
      if duuid.present?
        dr = user.device_registrations.find_or_create_by(duuid: duuid)

        dr.update(
          platform: os_platform || dr.platform,
          device_name: device_name || dr.device_name
        )
      end
    end

    def upsert_identity
      return false if user.identity_id
      @identity = Heimdall::User.find_by_email(invitation.email)&.data

      unless identity.id
        @temp_pass ||= SecureRandom.hex
        response =
          Heimdall::User.create(
            data: {
              email: invitation.email,
              phone_number: invitation.phone_number,
              preferred_first_name: invitation.first_name,
              last_name: invitation.last_name,
              password: temp_pass
            }
          )
        @identity = response&.data
      end

      if identity.id
        user.update(
          identity_id: identity.id,
          email: identity.email,
          phone_number: identity.phone_number,
          first_name: invitation.first_name,
          last_name: invitation.last_name
        )
      else
        @errors << {
          identity:
            'Something went wrong. Please try again or contact us at support@askzeta.com.'
        }
      end
    end

    def validator
      @validator ||= ClaimValidator.new(invitation: invitation, user: user)
    end

    def validate_invitation
      if invitation.claimer_id && user.persisted? &&
           invitation.claimer_id != user.id
        @errors << { invitation: 'This invitation has already been claimed.' }
      end

      if user.persisted? && invitation.existing_user_id &&
           user.id != invitation.existing_user_id
        @errors << {
          invitation:
            "Sorry, it doesn't look like you're the user that matches this invitation."
        }
        return false
      end

      if validator.errors.present?
        @errors = validator.errors
        return false
      end

      if ENV['SERVER_ENV'] != 'production' &&
           verification_code == User::PREPROD_2FA_CODE
        return true
      end

      # if a logged in user is trying to claim an invitation with
      # their user id on it, dont worry about the verification code if none
      #  is provided. If one is provided, validate it.
      skip_verification_code =
        invitation.existing_user_id && invitation.existing_user_id == user.id &&
          (verification_code.nil? || verification_code.empty?)

      return true if skip_verification_code

      unless verification_code.to_s == invitation.verification_code.to_s
        errors << {
          verification_code: 'Sorry, your verification is not correct.'
        }
        return false
      end
    end
  end
end
