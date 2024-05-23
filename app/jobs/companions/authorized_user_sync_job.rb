module Companions
  class AuthorizedUserSyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id:, companion_id:)
      account = Account.find_by(id: account_id)
      return true if account.closed?
      companion = account.companions.find_by(id: companion_id)

      AuthorizedUserSync.new(account: account, companion: companion).process
    end
  end
end
