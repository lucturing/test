module TypeMutators
  class User
    def self.present(user)
      {
        'accountApplications' => [],
        'completedOnboardingAt' => user.completed_onboarding_at&.iso8601,
        'email' => user.email,
        'firstName' => user.first_name,
        'globalId' => user.global_id,
        'id' => user.id.to_s,
        'lastName' => user.last_name,
        'partner' =>
          if user.onboarding_partner
            TypeMutators::User.present(user.onboarding_partner)
          else
            nil
          end,
        'pendingPartnerFirstName' => user.pending_partner_first_name,
        'pendingPartnerLastName' => user.pending_partner_last_name,
        'pendingRelationshipStatus' => user.pending_relationship_status,
        'phoneNumber' => user.phone_number,
        'profile' => TypeMutators::Profile.present(user.profile),
        'userType' => user.user_type,
        'seenFtes' => user.seen_ftes
      }
    end
  end
end
