module Activity
  module Accounts
    class Approved < Activity::Base
      EVENT = 'account_approved'

      def process
        AccountApplicationMailer.approved(user).deliver
      end

      def process_async
        process
      end
    end
  end
end
