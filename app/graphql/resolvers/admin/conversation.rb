module Resolvers
  module Admin
    class Conversation < BaseResolver
      argument :id, ID, required: true
      type Types::AdminConversationType, null: true

      def resolve(id:)
        return nil unless current_admin
        convo = ::Conversation.find_by(id: id)
        return nil if convo.blank?

        AdminLog.create(
          action: 'Resolvers::Admin::Conversation',
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: convo.id
        )
        convo
      end
    end
  end
end
