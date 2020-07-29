module Resolvers
  module Admin
    class Conversations < BaseResolver
      type [Types::AdminConversationType], null: true

      def resolve
        return ::Conversation.none unless current_admin

        ::Conversation.where(helpdesk: true).includes(:comments).order(
          'comments.created_at DESC'
        )
      end
    end
  end
end
