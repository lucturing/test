module Invitations
  class PassDeviceInitiator
    attr_reader :claim_token, :current_user, :errors, :identity, :request_ip

    def initialize(current_user:, claim_token:, request_ip: nil)
      @current_user = current_user
      @claim_token = claim_token
      @request_ip = request_ip
      @errors = []
    end

    def invitation
      @invitation ||= current_user.invitations.find_by(claim_token: claim_token)
    end

    def process
      if current_user.onboarding_partner
        @errors << { user: 'already has a partner' }
        return
      end

      unless invitation
        @errors << { claim_token: 'is invalid' }
        return
      end

      if invitation.claimed?
        @errors << { claim_token: 'is already claimed' }
        return
      end

      if User.find_by_email(invitation.email) ||
           Heimdall::User.find_by_email(invitation.email)&.data&.id
        @errors << { email: 'is already taken' }
        return
      end

      create_identity
      unless identity&.id
        @errors << { claim_token: identity.error || 'Something went wrong.' }
        return
      end

      unless user.update(identity_id: identity.id)
        @errors << { user: user.errors.full_messages }
        return
      end

      claim_invitation
      track_analytics
    end

    def user
      @user ||=
        User.new(
          user_type: 'partner',
          email: identity.email,
          phone_number: identity.phone_number,
          first_name: identity.preferred_first_name,
          last_name: identity.last_name,
          team_name: current_user.team_name,
          onboarding_status: 'pass-device-pre-password',
          last_ip: request_ip
        )
    end

    def temp_pass
      @temp_pass ||= SecureRandom.hex
    end

    def create_identity
      @identity ||=
        Heimdall::User.create(
          data: {
            email: invitation.email,
            phone_number: invitation.phone_number,
            preferred_first_name: current_user.pending_partner_first_name.to_s,
            last_name: current_user.pending_partner_last_name.to_s,
            password: temp_pass
          }
        )&.data
    end

    def track_analytics
      AnalyticsEvent.create(
        user: user,
        name: 'sign-up',
        data: {
          user_type: 'partner',
          path: 'pass-the-phone'
        }
      )
      Analytics::Tracker.track_p2_claimed(
        user: current_user,
        ip_address: request_ip
      )
    end

    def claim_invitation
      invitation.update(claimed_at: Time.current)
      Relationship.create_couple(
        user: current_user,
        partner: user,
        status: current_user.pending_relationship_status
      )

      user.reload.profile.update(
        street_address_1: current_user.profile.street_address_1,
        street_address_2: current_user.profile.street_address_2,
        city: current_user.profile.city,
        state: current_user.profile.state,
        zipcode: current_user.profile.zipcode,
        date_of_birth: current_user.pending_partner_date_of_birth,
        mailing_street_address_1: current_user.profile.mailing_street_address_1,
        mailing_street_address_2: current_user.profile.mailing_street_address_2,
        mailing_city: current_user.profile.mailing_city,
        mailing_state: current_user.profile.mailing_state,
        mailing_zipcode: current_user.profile.mailing_zipcode
      )

      current_user.update(
        pending_partner_first_name: nil,
        pending_partner_last_name: nil,
        pending_relationship_status: nil,
        pending_partner_date_of_birth: nil
      )
    end
  end
end
