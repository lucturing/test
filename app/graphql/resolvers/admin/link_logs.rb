module Resolvers
  module Admin
    class LinkLogs < BaseResolver
      PER_PAGE = 50
      argument :ids, [ID], required: false
      argument :page, Integer, required: false

      def resolve; end
    end
  end
end
