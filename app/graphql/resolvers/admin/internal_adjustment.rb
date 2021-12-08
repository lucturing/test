module Resolvers
  module Admin
    class InternalAdjustment < BaseResolver
      argument :internal_adjustment_id, ID, required: true

      type Types::InternalAdjustmentType, null: true

      def resolve(id:)
        return ::InternalAdjustment.none unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::InternalAdjustment',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        ::InternalAdjustment.find_by(id: id)
      end
    end
  end
end
