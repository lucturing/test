module Resolvers
  module Admin
    class Automation < BaseResolver
      type Types::AdminAutomationType, null: true

      argument :id, ID, required: true

      def resolve(id:)
        return nil unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::Automation',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        Admins::AutomationPresenter.new(
          automation:
            ::Automation
              .where(id: id)
              .includes(
                :creator,
                :automation_rules,
                automation_instances: [
                  :automation_disbursements,
                  tran: :applied_rules,
                  automation_disbursements: %i[transfer zeta_payee]
                ]
              )
              .first
        )
      end
    end
  end
end
