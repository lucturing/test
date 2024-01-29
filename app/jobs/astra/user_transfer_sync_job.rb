module Astra
  class UserTransferSyncJob < ActiveJob::Base
    queue_as :low

    def perform(user_id:)
      user = User.find_by(id: user_id)
      Astra::Transfers::Sync.new(user: user).process
    end
  end
end
