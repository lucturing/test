module Resolvers
  module Admin
    class Features < BaseResolver
      type [String], null: true

      def resolve
        return [] unless current_admin
        ::Feature.all
      end
    end
  end
end
