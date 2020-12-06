module Resolvers
  module Admin
    class ContentUpdates < BaseResolver
      type [Types::AdminContentUpdateType], null: true

      def resolve
        return ContentUpdate.none unless current_admin
        ::ContentUpdate.all.order(created_at: :desc)
      end
    end
  end
end
