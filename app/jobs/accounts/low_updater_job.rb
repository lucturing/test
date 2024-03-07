module Accounts
  class LowUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(account_id:)
      return true
      Accounts::UpdaterJob.new.perform(account_id: account_id)
    end
  end
end
