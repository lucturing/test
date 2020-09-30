module Resolvers
  module Admin
    class CxEmail < BaseResolver
      argument :id, ID, required: true

      type Types::AdminCxEmailType, null: true

      def resolve(id:)
        return nil unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::CxEmail',
          params: { id: id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        ::CxEmail.find_by(id: id)
      end
    end
  end
end
