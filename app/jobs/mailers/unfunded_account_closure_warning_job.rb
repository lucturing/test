module Mailers
  class UnfundedAccountClosureWarningJob < ActiveJob::Base
    queue_as :low

    def perform(account_id:)
      account = Account.find(account_id)
      return if account.closed? || account.last_current_balance != 0

      account.users.each do |user|
        AccountMailer.unfunded_account_closure_warning(
          user: user,
          account: account
        ).deliver
      end
    end
  end
end
