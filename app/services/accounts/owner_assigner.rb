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
      bi = account.bill_info
      bi = account.generate_bill_info_initial_state unless bi
      bi.ensure_shared_split_is_valid
      bi.save
    end
  end
end
