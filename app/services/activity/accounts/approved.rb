module Activity
  module Accounts
    class Approved < Activity::Base
      EVENT = 'account_approved'

      def process
        AnalyticsEvent.create(
          pfm_identity: user.reportable_identity,
          name: 'application-submitted',
          data: { response: 'pass' },
          source: 'ruby',
          target: 'mixpanel'
        )
        AccountApplicationMailer.approved(user).deliver
      end

      def process_async
        process
      end
    end
  end
end
