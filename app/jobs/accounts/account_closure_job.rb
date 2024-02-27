module Accounts
  class AccountClosureJob < ActiveJob::Base
    queue_as :low

    def perform(account_id:)
      account = Account.find(account_id)
      return if account.blank?

      system_admin = Admin.system_account
      Accounts::Closer
        .new(account: account, by: system_admin)
        .mark_pending_closure(
          closure_reason: 'Account was never funded',
          initiated_by: 'Zeta'
        )
    end
  end
end
