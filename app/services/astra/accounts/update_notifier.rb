module Astra
  module Accounts
    class UpdateNotifier
      attr_reader :account, :errors

      def initialize(account:)
        @account = account
        @errors = []
      end

      def process
        # TODO: Revisit this when/if we need to send
        # transaction updates to Astra's API. Consider
        # moving this to a background job or separate service
        # account
        #   .account_ownerships
        #   .where.not(astra_id: nil)
        #   .map do |account_ownership|
        #     WebhookMessage.create(
        #       message: WebhookMessage::BALANCE_UPDATE_MESSAGE,
        #       data: {
        #         institution_id: Astra::Utils.institution_id,
        #         resource_id: account_ownership.astra_id,
        #         event_type: Astra::Utils.balance_webhook_name
        #       },
        #       api_client_id: api_client_id
        #     )
        #   end
      end
    end
  end
end
