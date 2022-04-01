module Resolvers
  module Admin
    class AdminRecentActivity < BaseResolver
      argument :account_ids, [ID], required: true

      type [Types::AdminRecentActivityType], null: true

      def resolve(account_ids:)
        return nil unless current_admin

        ::SystemLog.where(
          context: 'admin_action',
          object_type: 'Account',
          object_id: account_ids
        )
      end
    end
  end
end
