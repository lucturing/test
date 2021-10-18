module Users
  class OwnerSyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id:, user_id:)
      account = Account.find_by(id: account_id)
      return true if account.closed?
      user = account.users.find_by(id: user_id)

      if ENV['SERVER_ENV'] != 'production' &&
           account.created_at <= 5.minutes.ago
        # just fail out. it keeps retrying
        return true
      end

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
