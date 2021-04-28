module Activity
  module Accounts
    class LowBalanceCloseWarning < Activity::Base
      include ApplicationHelper

      EVENT = 'low_balance_close_warning'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        return unless account
        already_received =
          user.email_logs.where(
            mailer_class: 'AccountMailer', mailer: 'account_close_warning'
          ).exists?

        if already_received || account.inactive_close_date.nil? ||
             account.inactive_close_date <= Time.current
          return
        end
        AccountMailer.account_close_warning(user: user, account: account)
          .deliver
      end

      def process_async
        process
      end
    end
  end
end
