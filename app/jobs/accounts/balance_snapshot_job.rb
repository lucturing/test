module Accounts
  class BalanceSnapshotJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        Accounts::BalanceSnapshotter.new(account: account).capture if account
      else
        Account
          .not_closed
          .select(:id)
          .map do |a|
            Accounts::BalanceSnapshotJob.perform_later(account_id: a.id)
          end
      end
    end
  end
end
