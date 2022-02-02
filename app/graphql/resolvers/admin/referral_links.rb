module Resolvers
  module Admin
    class ReferralLinks < BaseResolver
      argument :id, ID, required: true
      type [Types::AdminReferralLinkType], null: true

      def resolve(id:)
        return nil unless current_admin
        user = ::User.find_by(id: id)
        return nil unless user.present?
        user.referral_links
      end
    end
  end
end
