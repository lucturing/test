module Resolvers
  module Admin
    class ConversationFilterCounts < BaseResolver
      type Types::ConversationFilterCountType, null: true

      def resolve
        return nil unless current_admin

        convos = ::Conversation.where(helpdesk: true)

        OpenStruct.new(
          unread_conversations: convos.unread.count,
          in_progress_conversations: convos.in_progress_unread.count,
          waiting_on_cx: convos.waiting_on_cx.count,
          waiting_on_user: convos.waiting_on_user.count,
          waiting_on_product: convos.waiting_on_prod.count,
          waiting_on_tp: convos.waiting_on_treasury_prime.count,
          waiting_on_plaid: convos.waiting_on_plaid.count,
          waiting_on_pm: convos.waiting_on_piermont.count,
          escalated: convos.where(product_raised: true).count
        )
      end
    end
  end
end
