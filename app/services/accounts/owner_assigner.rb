module Accounts
  class OwnerAssigner
    attr_reader :account, :user, :async_owner_sync, :account_ownership
    MAX_SYNC_RETRIES = 10

    def initialize(account:, user:, async_owner_sync: false)
      @account = account
      @user = user
      @async_owner_sync = async_owner_sync
    end

    def process
      return false if AccountOwnership.exists?(account: account, user: user)
      @account_ownership = AccountOwnership.create(account: account, user: user)
      if account_ownership.persisted?
        sync_owner_id
      else
        ErrorLog.create(
          data: {
            account_id: account.id,
            user_id: user.id
          },
          location: self.class.name,
          message: 'Owner could not be assigned to account',
          source: account
        )
      end
    end

    def sync_owner_id
      return if user.fake_partner?

      if async_owner_sync
        Users::OwnerSyncJob.perform_later(
          account_id: account.id,
          user_id: user.id
        )
        return
      end

      # attempt immediate owner sync
      Users::OwnerSync.new(account: account, user: user).process

      if ENV['SERVER_ENV'] != 'test'
        retry_count = 0
        while !account_ownership.reload.tp_owner_id &&
                retry_count < MAX_SYNC_RETRIES
          sleep(2)
          Users::OwnerSync.new(account: account, user: user).process
          retry_count += 1
        end
      end

      if !account_ownership.tp_owner_id
        # have to do it async now - cant keep retrying
        Users::OwnerSyncJob.perform_later(
          account_id: account.id,
          user_id: user.id
        )
        Canary::Escalations::Sre.notify(
          "AccountOwnership #{account_ownership.id} did not sync owner id",
          { account_ownership_id: account_ownership.id }
        )
      end
    end
  end
end
