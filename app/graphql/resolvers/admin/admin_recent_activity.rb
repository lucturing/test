module Resolvers
  module Admin
    class AdminRecentActivity < BaseResolver
      argument :account_ids, [ID], required: true

      type [Types::AdminRecentActivityType], null: true

      def resolve(account_ids:)
        return nil unless current_admin

        ::SystemLog
          .where(
            context: 'admin_action',
            source_type: 'Account',
            source_id: account_ids
          )
          .order(created_at: :desc)
      end
    end
  end
end
