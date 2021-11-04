module Statements
  class GenerateJob < ActiveJob::Base
    queue_as :urgent

    def perform(
      account_id:,
      month: 1.month.ago.month,
      year: 1.month.ago.year,
      skip_notifications: false
    )
      account = Account.find(account_id)
      Statements::Upserter.new(
        account: account,
        month: month,
        year: year,
        skip_notifications: skip_notifications
      ).process
    end
  end
end
