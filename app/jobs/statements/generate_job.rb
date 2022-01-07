module Statements
  class GenerateJob < ActiveJob::Base
    queue_as :urgent

    def perform(
      account_id: nil,
      month: 1.month.ago.month,
      year: 1.month.ago.year,
      skip_notifications: false
    )
      if account_id
        account = Account.find(account_id)
        Statements::Upserter.new(
          account: account,
          month: month,
          year: year,
          skip_notifications: skip_notifications
        ).process
      else
        Statement.enqueue_all_account_monthly_statements(
          month: month,
          year: year,
          skip_notifications: skip_notifications
        )
      end
    end
  end
end
