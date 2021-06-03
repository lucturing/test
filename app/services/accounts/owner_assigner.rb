module Accounts
  class OwnerAssigner
    attr_reader :account, :user

    def initialize(account:, user:)
      @account = account
      @user = user
    end

    def process
      return false if AccountOwnership.exists?(account: account, user: user)
      account.account_ownerships.create(user: user)
      update_bill_info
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
