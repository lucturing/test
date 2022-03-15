module Resolvers
  module Admin
    class CheckDeposit < BaseResolver
      type Types::AdminCheckDepositType, null: true

      argument :id, ID, required: true

      def resolve(id:)
        return nil unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::CheckDeposit',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::CheckDeposit.find_by(id: id)
      end
    end
  end
end
