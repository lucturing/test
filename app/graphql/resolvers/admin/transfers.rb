module Resolvers
  module Admin
    class Transfers < BaseResolver
      type [Types::TransferType], null: true

      argument :creator_id, ID, required: true

      def resolve(creator_id:)
        return ::Transfer.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::Transfers',
          params: { id: creator_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        creator = ::User.find_by(id: creator_id)
        transfers =
          ::Transfer.where(
            creator_id: [creator.id, creator.partner&.id].compact
          )
      end
    end
  end
end
