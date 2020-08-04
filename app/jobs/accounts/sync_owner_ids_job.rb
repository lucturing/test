module Accounts
  class SyncOwnerIdsJob < ActiveJob::Base
    queue_as :accounts

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        Treasury::Person.new.update_local_person_ids_from_account(
          account: account
        )
        if account.reload.users.pluck(:tp_person_id).include?(nil)
          Accounts::SyncOwnerIdsJob.set(wait_until: 5.minutes.from_now)
            .perform_later(account_id: account_id)
        end
      else
        Accounts::SyncOwnerIdsJob.perform_later(account_id: account_id)
      end
    end
  end
end
