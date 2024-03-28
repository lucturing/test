module Activity
  module Accounts
    class Denied < Activity::Base
      EVENT = 'account_denied'

      def account_app
        @account_app ||= AccountApplication.find_by(id: meta['id'])
      end

      def process
        unless account_app
          AccountApplicationMailer.rejected_joint(user).deliver
          return
        end

        return if account_app.skip_notifications?

        AnalyticsEvent.create(
          user: user,
          name: 'application-submitted',
          data: {
            response: 'fail'
          },
          source: 'ruby',
          target: 'mixpanel'
        )

        if account_app.joint?
          AccountApplicationMailer.rejected_joint(user).deliver
        elsif account_app.individual?
          AccountApplicationMailer.rejected_individual(user: user).deliver
        elsif account_app.additional?
          AccountApplicationMailer.rejected_additional_owner(
            user: user,
            account: account_app.result_account
          ).deliver
        end
      end

      def process_async
        process
      end
    end
  end
end
