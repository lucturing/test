module Resolvers
  module Admin
    class Automation < BaseResolver
      type Types::AdminAutomationType, null: true

      argument :id, ID, required: true

      def resolve(id:)
        return nil unless current_admin

        automation = ::Automation.find_by(id: id)

        AdminLog.create(
          action: 'Resolvers::Admin::Automation',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        automation
      end
    end
  end
end
