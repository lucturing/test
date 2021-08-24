module Accounts
  class OwnerAssigner
    attr_reader :account, :user

    def initialize(account:, user:)
      @account = account
      @user = user
    end

    def process
      return false if AccountOwnership.exists?(account: account, user: user)
      ao = AccountOwnership.create(account: account, user: user)
      if ao.persisted?
        update_bill_info

        # attempt immediate owner sync
        Users::OwnerSync.new(account: account, user: user).process

        unless user.reload.owner_id_for_account(account).present?
          # attempt immediate owner sync again
          sleep(2)
          Users::OwnerSync.new(account: account, user: user).process
        end

        unless user.reload.owner_id_for_account(account).present?
          # have to do it async now - cant keep retrying
          Users::OwnerSyncJob.perform_later(
            account_id: account.id,
            user_id: user.id
          )
        end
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

    def update_bill_info
      account.reload unless account.users.include?(user)
      unless BillInfo.exists?(account: account)
        account.bill_info = BillInfo.create(account: account)
      end
      account.bill_info.ensure_shared_split_is_valid
      account.bill_info.save
    end
  end
end
