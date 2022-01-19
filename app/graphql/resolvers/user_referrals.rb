module Resolvers
  class UserReferrals < BaseResolver
    type [Types::ReferralType], null: true

    def resolve
      return ReferralLog.none unless current_user
      links =
        ReferralLink
          .joins(:referral_logs)
          .where(owner_id: current_user.all_relationship_user_ids)

      ReferralLog.where(referral_link: links).valid.claimed.not_expired
    end
  end
end
