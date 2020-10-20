module Resolvers
  module Admin
    class Cohorts < BaseResolver
      type [String], null: true

      def resolve
        return nil unless current_admin
        ::User.distinct(:cohort).pluck(:cohort).compact
      end
    end
  end
end
