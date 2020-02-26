module Activity
  module Accounts
    class AccountCreatedAsPrimary < Activity::Base
      EVENT = 'account_created_as_primary'

      def process
        AccountApplicationMailer.approved(user).deliver
      end

      def process_async
        process
      end
    end
  end
end