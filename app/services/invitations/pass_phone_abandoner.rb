module Invitations
  class PassPhoneAbandoner
    attr_reader :user, :errors

    def initialize(user:)
      @user = user
      @errors = []
    end

    def process
      unless user.onboarding_partner
        @errors << { user: 'must have a partner' }
        return
      end

      if user.onboarding_partner.person_applications.present?
        @errors << { user: 'cannot do this' }
        return
      end

      user.update(
        pending_partner_first_name: user.onboarding_partner.first_name,
        pending_partner_last_name: user.onboarding_partner.last_name,
        pending_partner_date_of_birth:
          user.onboarding_partner.profile&.date_of_birth,
        pending_relationship_status: user.relationships.last.status
      )

      Heimdall::User.destroy(user.onboarding_partner.identity_id)
      user.onboarding_partner.profile.destroy
      user.onboarding_partner.destroy
      user.relationships.last.destroy
      user.invitations.last.unclaim!
    end
  end
end
