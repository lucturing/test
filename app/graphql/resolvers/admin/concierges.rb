module Resolvers
  module Admin
    class Concierges < BaseResolver
      type [Types::AdminType], null: true

      def resolve
        return Admin.none unless current_admin
        ::Admin.concierge
      end
    end
  end
end
