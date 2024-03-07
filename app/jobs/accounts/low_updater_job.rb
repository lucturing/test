module Accounts
  class LowUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(account_id:)
      Accounts::UpdaterJob.new(account_id: account_id).perform
    end
  end
end
