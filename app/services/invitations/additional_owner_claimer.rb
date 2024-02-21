module Invitations
  class AdditionalOwnerClaimer
    attr_reader :invitation,
                :current_user,
                :errors,
                :verification_code,
                :identity,
                :duuid,
                :request_ip,
                :device_name,
                :os_platform

    delegate :email, :phone_number, :sender, to: :invitation

    def initialize(
      invitation:,
      user:,
      verification_code:,
      duuid: nil,
      request_ip: nil,
      os_platform: nil,
      device_name: nil
    )
      @invitation = invitation
      @user = user
      @verification_code = verification_code
      @duuid = duuid
      @request_ip = request_ip
      @os_platform = os_platform
      @device_name = device_name
      @errors = []
    end

    def user
      @user ||= user || User.new
    end

    def temp_pass
      return nil if user&.persisted? # if existing user is signed in, no password overriding
      @temp_pass ||= SecureRandom.hex
    end

    def auth_token
      identity&.auth_token ? identity&.auth_token : user.auth_token
    end

    def process
      if user.persisted? && user.id != invitation.existing_user_id
        @errors << {
          invitation:
            "Sorry, it doesn't look like you're the user that matches this invitation."
        }
        return false
      end

      validate_invitation
      return false if errors.present?

      upsert_identity
      unless identity.id
        @errors << {
          claim_token:
            'Something went wrong. Please try again or contact us at support@askzeta.com.'
        }
      end

      user.update(identity_id: identity.id)

      claim_invitation
      record_device_token
      track_analytics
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

    def track_analytics
      AnalyticsEvent.create(
        user: user,
        name: 'sign-up',
        data: {
          user_type: 'partner',
          path: 'invite'
        }
      )
      Analytics::Tracker.track_p2_claimed(user: user, ip_address: request_ip)
    end

    def claim_invitation
      Relationship.create_couple(
        user: sender,
        partner: user,
        status: sender.pending_relationship_status
      )

      partner_profile = user.onboarding_partner.profile
      user.profile.update(
        street_address_1: partner_profile.street_address_1,
        street_address_2: partner_profile.street_address_2,
        city: partner_profile.city,
        state: partner_profile.state,
        zipcode: partner_profile.zipcode,
        date_of_birth: sender.pending_partner_date_of_birth,
        mailing_street_address_1: partner_profile.mailing_street_address_1,
        mailing_street_address_2: partner_profile.mailing_street_address_2,
        mailing_city: partner_profile.mailing_city,
        mailing_state: partner_profile.mailing_state,
        mailing_zipcode: partner_profile.mailing_zipcode
      )

      sender.update(
        pending_partner_first_name: nil,
        pending_partner_last_name: nil,
        pending_relationship_status: nil,
        pending_partner_date_of_birth: nil
      )
      invitation.update(claimed_at: Time.current)
    end

    def upsert_identity
      return @identity if @identity
      @identity =
        if user.identity_id
          Heimdall::User.find_by_id(user.identity_id)&.data
        else
          Heimdall::User.find_by_email(invitation.email)&.data
        end

      unless identity.id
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
    end

    def validator
      @validator ||= ClaimValidator.new(invitation: invitation)
    end

    def validate_invitation
      if validator.errors.present?
        @errors = validator.errors
        return false
      end

      unless verification_code.to_s == invitation.verification_code.to_s
        errors << {
          verification_code: 'Sorry, your verification is not correct.'
        }
        return false
      end
    end
  end
end
