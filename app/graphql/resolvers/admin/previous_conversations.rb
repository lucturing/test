module Resolvers
  module Admin
    class PreviousConversations < BaseResolver
      type [Types::AdminConversationType], null: true

      argument :user_id, ID, required: true

      def resolve(user_id:)
        return nil unless current_admin
        user = ::User.find_by(id: user_id)
        return nil unless user.present?
        user
          .conversations
          .where(helpdesk: true)
          .order(created_at: :desc)
          .first(3)
      end
    end
  end
end
