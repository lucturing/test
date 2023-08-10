module Resolvers
  class Household < BaseResolver
    argument :id, ID, required: true

    type Types::HouseholdType, null: true

    def resolve(id:)
      return nil unless current_user

      current_user.households.find_by(id: id)
    end
  end
end
