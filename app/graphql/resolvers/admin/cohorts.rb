module Resolvers
  module Admin
    class Cohorts < BaseResolver
      type [Types::CohortType], null: true

      def resolve
        return nil unless current_admin
        ::Cohort.all
      end
    end
  end
end
