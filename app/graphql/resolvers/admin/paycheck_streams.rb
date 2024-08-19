module Resolvers
  module Admin
    class PaycheckStreams < BaseResolver
      type [Types::AdminPaycheckStreamType], null: true

      argument :account_id, ID, required: true

      def resolve(account_id:)
        return ::PaycheckStream.none unless current_admin

        account = ::Account.find_by(id: account_id)

        return ::PaycheckStream.none unless account

        AdminLog.create(
          action: self.class.name,
          params: {
            id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::PaycheckStream.where(account:)
      end
    end
  end
end
