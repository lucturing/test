module Activity
  module Counterparties
    class VerificationReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'link_micro_deposits'

      def counterparty
        @counterparty ||= user.counterparties.find_by(id: meta['id'])
      end

      def process
        if counterparty.nil? ||
             counterparty.plaid_verification_status !=
               Counterparty::MANUAL_VERIFICATION_KEY
          return false
        end
        PushNotifications::Creator.new(
          user: user,
          title: 'Finish linking your account',
          body:
            "Check your #{
              counterparty.plaid_institution_name
            } for two small deposits and enter the amounts in Zeta.",
          event: EVENT,
          meta: meta.merge(grouping: 'counterparties')
        ).create
      end

      def process_async
        process
      end
    end
  end
end
