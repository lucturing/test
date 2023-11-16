module Tasks
  class DailyRolloverJob < ActiveJob::Base
    queue_as :urgent

    def perform
      if Date.current.day == 1
        # month rollover handles balance snapshots, it just needs the data
        # immediately which is not guaranteed with the batch jobs
        Accounts::MonthRolloverJob.perform_later
      else
        Accounts::BalanceSnapshotJob.perform_later
      end
      ExternalAccounts::BalanceSnapshotJob.perform_later
      Accounts::RollingBalanceUpdaterJob.perform_later

      # Subscriptions
      SubscriptionInvoices::DunningProcessorJob.perform_later
      SubscriptionInvoices::ProcessorJob.perform_later
      Subscriptions::FeatureDisablementJob.perform_later
    end
  end
end
