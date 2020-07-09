module Maintenance
  class Tasks
    SNAPSHOT_HOUR = 4
    BALANCE_UPDATE_HOUR = 8
    TRANSFER_HOUR = 11

    # sameday ACH cutoff is 8:30a PST
    # standard ACH cutoff is 12:45p PST

    # 5p PST transfers on a friday wont go till Monday

    def p_time
      Time.now.utc.in_time_zone('Pacific Time (US & Canada)')
    end

    def run_hourly
      Transfers::SubmittalJob.perform_later if p_time.hour == TRANSFER_HOUR
      Mailers::DigestMailerJob.perform_later
      Accounts::BalanceSnapshotJob.perform_later if p_time.hour == SNAPSHOT_HOUR
      if p_time.hour == BALANCE_UPDATE_HOUR
        Accounts::BalanceNotificationJob.perform_later
      end
      Counterparties::AchUpdaterJob.perform_later if p_time.hour % 2 == 0
      true
    end

    def run_daily
      Alerter::ExpireJob.perform_later
      Cards::UpdateCardJob.perform_later
      Cards::UsageReminderJob.perform_later
      AccountApplications::ReminderJob.perform_later
      true
    end

    def run_account_updates
      Accounts::UpdaterJob.perform_later
      true
    end
  end
end
