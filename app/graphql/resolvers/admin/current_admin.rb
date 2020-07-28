module Resolvers
  module Admin
    class CurrentAdmin < BaseResolver
      type Types::AdminType, null: true

      def resolve
        current_admin
      end
    end
  end
end
