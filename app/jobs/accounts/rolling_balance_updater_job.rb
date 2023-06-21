module Accounts
  class RollingBalanceUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        account = Account.find_by(id: id)
        Accounts::RollingBalanceUpdater.new(account: account).process
      else
        Account
          .not_closed
          .not_demo
          .select(:id)
          .map do |a|
            Accounts::RollingBalanceUpdaterJob.perform_later(id: a.id)
          end
      end
    end
  end
end
