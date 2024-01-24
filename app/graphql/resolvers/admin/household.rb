module Resolvers
  module Admin
    class Household < BaseResolver
      argument :id, ID, required: true

      type Types::AdminHouseholdType, null: true

      def resolve(id:)
        return nil unless current_admin

        ::Household.find(id)
      end
    end
  end
end
