module Backfills
  class UpdateDefaultReserveWindowJob < ActiveJob::Base
    queue_as :ultralow
    # Smart Reserve users can customize their Bill Reserve range options.
    # Their current selection should be respected and should not change.
    # Accounts not subscribed to Smart Reserve and defaulted to 14 days
    # should have their BR window updated to 31 days.
    def perform(account_id: nil)
      if account_id
        a = Account.find(account_id)
        a.update_bill_reserve_window(days: 31) if a.present?
      else

        Account
          .not_closed
          .joins(:team)
          .where.not(team: {
                       id: Team
                       .active
                       .joins(:enabled_features)
                       .where(enabled_features: { name: TeamFeature::SMART_BILLS })
                       .select(:id)
                     })
          .where(bill_reserve_window_days: 14)
          .pluck(:id)
          .map { |account_id| UpdateDefaultReserveWindowJob.perform_later(account_id:) }
      end
    end
  end
end
