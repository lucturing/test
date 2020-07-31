module Activity
  module Accounts
    class Denied < Activity::Base
      EVENT = 'account_denied'

      def process
        AccountApplicationMailer.rejected(user).deliver
      end

      def process_async
        process
      end
    end
  end
end
