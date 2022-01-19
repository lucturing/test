module Resolvers
  class UserReferrals < BaseResolver
    type [Types::ReferralType], null: true

    def resolve
      return ReferralLog.none unless current_user

      ReferralLog.where(referrer: current_user).valid.claimed.not_expired
    end
  end
end
