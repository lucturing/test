module Activity
  module Accounts
    class LowBalanceCloseWarning < Activity::Base
      include ApplicationHelper

      EVENT = 'low_balance_close_warning'

      def process
        already_received =
          user.email_logs.where(
            mailer_class: 'AccountMailer', mailer: 'account_close_warning'
          ).exists?
        unless already_received
          AccountMailer.account_close_warning(user: user).deliver
        end
      end

      def process_async
        process
      end
    end
  end
end
