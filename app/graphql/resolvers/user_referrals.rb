module Resolvers
  class UserReferrals < BaseResolver
    type [Types::ReferralType], null: true

    def resolve
      return ReferralLog.none unless current_user

      ReferralLog
        .joins(:referral_link)
        .where(
          referral_links: {
            owner: current_user.me_and_partners,
            deactivated_at: nil
          }
        )
        .valid
        .not_consumed
        .claimed
    end
  end
end
