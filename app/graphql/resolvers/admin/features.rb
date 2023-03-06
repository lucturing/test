module Resolvers
  module Admin
    class Features < BaseResolver
      type [String], null: true

      def resolve
        return [] unless current_admin
      end
    end
  end
end
