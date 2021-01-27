module Users
  class OwnerSyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id:, user_id:)
      account = Account.find_by(id: account_id)
      user = account.users.find_by(id: user_id)

      unless account && user
        raise Exception.new(
                "could not sync owner for account_id ##{
                  account_id
                } and user_id ##{user_id}"
              )
      end
      OwnerSync.new(account: account, user: user).process
    end
  end
end
