module Kyc
  module ManualReview
    class ConversationArchiver
      attr_reader :doc_req, :errors

      delegate :conversation, to: :doc_req, allow_nil: true

      def initialize(doc_req:)
        @doc_req = doc_req
        @errors = []
      end

      def process
        return unless conversation.present?
        return if conversation.resolved_at.present?

        # close convo for user
        conversation.user_conversations.map do |user_convo|
          user_convo.update(deleted_at: Time.now.utc)
        end
        # mark read & resolved for admin
        conversation.update(
          resolved_at: Time.current,
          resolved_by_id: Admin.system_account.id,
          sam_disabled_at: Time.current,
          helpdesk_status: 'resolved',
          status: 'closed'
        )
      end
    end
  end
end
