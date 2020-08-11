module Resolvers
  module Admin
    class Conversation < BaseResolver
      argument :id, ID, required: true
      type Types::AdminConversationType, null: true

      def resolve(id:)
        return nil unless current_admin
        convo = ::Conversation.find_by(id: id)
        current_admin.id == convo.assigned_admin_id ? convo : nil
      end
    end
  end
end
