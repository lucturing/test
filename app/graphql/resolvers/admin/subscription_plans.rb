module Resolvers
  module Admin
    class SubscriptionPlans < BaseResolver
      type [Types::SubscriptionPlanType], null: true

      def resolve
        return ::SubscriptionPlan.none unless current_admin

        ::SubscriptionPlan.active
      end
    end
  end
end
