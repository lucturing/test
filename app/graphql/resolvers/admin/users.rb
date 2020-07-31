module Resolvers
  module Admin
    class Users < BaseResolver
      argument :ids, [ID], required: true

      type [Types::AdminUserType], null: true

      def resolve(ids:)
        return ::User.none unless current_admin

        User.where(id: ids)
      end
    end
  end
end
