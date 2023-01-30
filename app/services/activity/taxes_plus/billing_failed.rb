module Activity
  module TaxesPlus
    class BillingFailed < Activity::Base
      include ApplicationHelper

      attr_reader :comment

      EVENT = 'taxes_plus_billing_failed'

      def tax_filing
        @tax_filing ||= user.tax_filings.find_by(id: meta['tax_filing_id'])
      end

      def process
        return false unless tax_filing

        convo =
          Conversation.create(
            subject: 'Your tax return',
            helpdesk: true,
            chat_enabled: true
          )

        tax_filing.filing_users.map do |u|
          convo.user_conversations.create(user_id: u.id)
        end

        message =
          "Hi there, we were unable to charge your Taxes+ payment on your Zeta account. Are you able to fund your account so we can process this payment?\n\nNot resolving this payment issue within 7 days will results in a voided return."
        @comment =
          convo.comments.create(body: message, creator: Admin.system_account)
        Canary::Escalations::Cx.notify(
          summary: 'Tax filing billing failed',
          data: {
            filing_id: tax_filing.id,
            user_id: tax_filing.user_id
          }
        )
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
