module Statements
  class GenerateJob < ActiveJob::Base
    queue_as :low

    def perform(
      account_id: nil,
      month: 1.month.ago.month,
      year: 1.month.ago.year
    )
      if account_id
        account = Account.find(account_id)
        Statements::Upserter.new(
          account:,
          month:,
          year:
        ).process
      else
        Statement.enqueue_all_account_monthly_statements(
          month:,
          year:
        )
      end
    end
  end
end
