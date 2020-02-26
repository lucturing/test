module Activity
  module Accounts
    class AccountDeniedAsPartner < Activity::Base
      EVENT = 'account_denied_as_partner'

      def process
        AccountApplicationMailer.rejected(user).deliver
      end

      def process_async
        process
      end
    end
  end
end