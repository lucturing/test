module Activity
  module Accounts
    class FundingTransferCanceled < Activity::Base
      include ApplicationHelper

      SUBJECT = 'FUNDING OUR ACCOUNT'
      EVENT = 'funding_transfer_canceled'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        return if account.initially_funded_at? || convo.blank?

        convo.user_conversations.create(user_id: user.id)

        message = <<~MSG_ONE
          Hi there #{user.first_name}!
          
          It looks like you canceled your recent transfer to your Zeta account. We understand that things come up, so we wanted to reach out and offer our help! Did you decide not to pursue Zeta after all? Or maybe you're waiting for payday. Whatever the case may be, we are so here for you! Just reply to this message, and we'll respond lickety-split.

          For real, though. If there was something that you didn't like about the process, or if it was confusing, let us know. We want to hear about it!
        MSG_ONE

        Comment.create!(
          [
            {
              body: message,
              creator: Admin.system_account,
              conversation: convo
            }
          ]
        )
      end

      def process_async
        process
      end

      def convo
        @convo ||=
          begin
            return if existing_convo.present?

            ikey = "activity.#{EVENT}.#{user.id}"
            IdempotencyKey.create(
              key: ikey,
              location: self.class.name,
              user_id: user.id
            )
            Conversation.create(
              subject: SUBJECT,
              helpdesk: true,
              chat_enabled: true,
              code: Conversation::PRODUCT_CODE
            )
          rescue ActiveRecord::RecordNotUnique
            nil
          end
      end

      def existing_convo
        Conversation.find_by(subject: SUBJECT, code: Conversation::PRODUCT_CODE)
      end
    end
  end
end
