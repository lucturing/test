module Accounts
  class MonthRolloverJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        account = Account.find_by(id: id)
        Accounts::MonthRollover.new(account: account).process if account
      else
        Accounts::MonthRollover.enqueue
      end
    end
  end
end
