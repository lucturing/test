module Statements
  class GenerateJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id:)
      account = Account.find(account_id)
      Statements::Upserter.new(account: account)

      OverviewPrefetcher.new(user: user).process if user
    end
  end
end
