module Resolvers
  module Admin
    class Paycheck < BaseResolver
      type Types::PaycheckType, null: true

      argument :id, ID, required: true

      def resolve(id:)
        return nil unless current_admin

        paycheck = ::Paycheck.find_by(id: id)

        AdminLog.create(
          action: 'Resolvers::Admin::Paycheck',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        paycheck
      end
    end
  end
end
