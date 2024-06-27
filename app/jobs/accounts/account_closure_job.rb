module Accounts
  class AccountClosureJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id:)
      account = Account.find_by(id: account_id)
      return if account.blank?

      system_admin = Admin.system_account
      Accounts::Closer
        .new(account:, by: system_admin)
        .mark_pending_closure(
          closure_reason: 'account is inactive with no balance',
          initiated_by: 'inactive account'
        )
    end
  end
end
