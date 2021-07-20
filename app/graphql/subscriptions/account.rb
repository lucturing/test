module Subscriptions
  class Account < BaseSubscription
    argument :account_id, ID, required: true
    type Types::AccountType

    def subscribe(account_id:)
      return nil unless current_user
      current_user.accounts.find_by(id: account_id)
    end

    def update(account_id:)
      return nil unless current_user
      current_user.accounts.find_by(id: account_id)
    end
  end
end
