module Accounts
  class SunsetClosureJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        account = Account.find_by(id:)
        return if account.blank?

        system_admin = Admin.system_account
        Accounts::Closer
          .new(account:, by: system_admin)
          .mark_pending_closure(
            closure_reason: 'sunset',
            initiated_by: 'sunset'
          )

      else
        Account.open.where(last_current_balance: 0,
                           last_available_balance: 0).pluck(:id).map do |i|
          Accounts::AccountClosureJob.perform_later(id: i)
        end
      end
    end
  end
end
