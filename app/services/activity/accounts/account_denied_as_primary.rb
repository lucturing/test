module Activity
  module Accounts
    class AccountDeniedAsPrimary < Activity::Base
      EVENT = 'account_denied_as_primary'

      def process
        AccountApplicationMailer.rejected(user).deliver
      end

      def process_async
        process
      end
    end
  end
end