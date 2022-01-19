module Resolvers
  class Referrals < BaseResolver
    type [Types::ReferralType], null: true

    def resolve
      return ReferralLog.none unless current_user

      ReferralLog.valid.claimed.not_expired.where(owner: current_user)
    end
  end
end
