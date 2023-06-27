module Tasks
  class DailyRolloverJob < ActiveJob::Base
    queue_as :urgent

    def perform
      Accounts::MonthRolloverJob.perform_later if Date.current.day == 1
      Accounts::BalanceSnapshotJob.perform_later
      ExternalAccounts::BalanceSnapshotJob.perform_later
      Accounts::RollingBalanceUpdaterJob.perform_later
      SubscriptionInvoices::ProcessorJob.perform_later
    end
  end
end
