module Backfills
  class AvgDailyBalLastMonthJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        a = Account.find(account_id)
        Accounts::MonthRollover.new(account: a).capture_balances
      else
        Account
          .not_closed
          .select(:id)
          .map { |id| AvgDailyBalLastMonthJob.perform_later(account_id: id) }
      end
    end
  end
end
