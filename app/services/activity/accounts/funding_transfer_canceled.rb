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
          Hi #{user.first_name}, I noticed you canceled your transfer.  What went wrong? We want to hear about your experience. 

          You'll see Zeta's true potential once you start using all the features — we'd love to help you get your account set up. Is there something we can do to make your first deposit easier?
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
