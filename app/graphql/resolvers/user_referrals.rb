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
            owner_type: 'User'
          }
        )
        .valid
        .claimed
        .not_expired
    end
  end
end
