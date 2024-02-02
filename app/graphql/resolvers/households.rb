module Resolvers
  class Households < BaseResolver
    type [Types::HouseholdType], null: true

    def resolve
      return ::Household.none unless current_user

      current_user.households.order(:id)
    end
  end
end
