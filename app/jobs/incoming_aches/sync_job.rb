module IncomingAches
  class SyncJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil, from: nil, to: nil)
      IncomingAches::Sync.new(from: from, to: to, account_id: account_id)
        .process
    end
  end
end
