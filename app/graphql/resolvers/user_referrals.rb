module Resolvers
  class UserReferrals < BaseResolver
    type [Types::ReferralType], null: true

    def resolve
      return ReferralLog.none unless current_user

      ReferralLog
        .joins(:referral_link)
        .where(
          referral_links: {
            owner_id: current_user.all_relationship_user_ids,
            owner_type: 'User',
            deactivated_at: nil
          }
        )
        .valid
        .claimed
    end
  end
end
