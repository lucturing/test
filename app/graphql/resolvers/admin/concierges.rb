module Resolvers
  module Admin
    class Concierges < BaseResolver
      type [Types::AdminType], null: true

      def resolve
        ::Admin.concierge
      end
    end
  end
end
