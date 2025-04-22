module Accounts
  class SunsetClosureJob < ActiveJob::Base
    queue_as :low

    EXCLUDE_IDS = [
      7627,
      16_005,
      1392,
      17_479,
      8223,
      12_645,
      7092,
      8431,
      8210,
      11_062,
      1048,
      7530,
      7540,
      1345,
      8325,
      9747
    ]

    def perform(id: nil)
      if id
        return false if id.to_i.in?(EXCLUDE_IDS)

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
        Account.open.not_demo.where(
          last_current_balance: 0,
          last_available_balance: 0
        ).where.not(id: Accounts::SunsetClosureJob::EXCLUDE_IDS).first(250).pluck(:id).map do |i|
          Accounts::SunsetClosureJob.perform_later(id: i)
        end
      end
    end
  end
end
