module Astra
  class UserTransferSyncJob < ActiveJob::Base
    queue_as :low

    def perform(user_id:)
      user = User.find_by(id: user_id)
      user
        .account_ownerships
        .where.not(astra_id: nil)
        .map do |account_ownership|
          Astra::Transfers::Sync.new(
            user: user,
            account: account_ownership.account
          ).process
        end
    end
  end
end
