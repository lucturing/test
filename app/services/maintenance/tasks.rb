module Maintenance
  class Tasks
    ENQUEUE_BALANCE_UPDATES_HOUR = 3
    KPI_HOUR = 0

    # sameday ACH cutoff is 8:30a PST
    # standard ACH cutoff is 12:45p PST
    TRANSFER_STANDARD_HOUR = 11
    TRANSFER_SAMEDAY_HOUR = 7
    STATUS_UPDATE_HOURS = [0, 4, 8, 12, 16, 20]
    TRANSFER_DIGEST_HOUR = TRANSFER_STANDARD_HOUR + 1
    PAYMENT_DIGEST_HOUR = TRANSFER_DIGEST_HOUR + 1

    PAY_SOMEONE_NOTIF_HOUR = 5
    FEE_REPORT_DAY = 1

    DAY_ROLLOVER_HOUR = 21 # 9p PT, 12a ET

    def p_time
      Time.now.utc.in_time_zone('Pacific Time (US & Canada)')
    end

    def run_hourly
      if p_time.hour == DAY_ROLLOVER_HOUR
        ::Tasks::DailyRolloverJob.perform_later
      end

      if p_time.hour == TRANSFER_STANDARD_HOUR
        Transfers::StandardBatchJob.perform_later
        Canary::Feeder.trigger(
          'transfers.failed_submit_checker',
          {
            async: true,
            wait_until: 15.minutes.from_now,
            service: Transfer::DEFAULT_SERVICE
          }
        )
      end
      if p_time.hour == TRANSFER_SAMEDAY_HOUR
        Transfers::SamedayBatchJob.perform_later
        Canary::Feeder.trigger(
          'transfers.failed_submit_checker',
          {
            async: true,
            wait_until: 15.minutes.from_now,
            service: Transfer::SAMEDAY_SERVICE
          }
        )
      end
      if p_time.hour == TRANSFER_DIGEST_HOUR
        Mailers::TransferDigestMailerJob.perform_later
      end
      if p_time.hour == PAYMENT_DIGEST_HOUR
        Mailers::PaymentDigestMailerJob.perform_later
      end
      Mailers::DigestMailerJob.perform_later

      if p_time.hour == ENQUEUE_BALANCE_UPDATES_HOUR
        Accounts::BalanceNotificationJob.perform_later
        Accounts::OverdrawnReminderJob.perform_later
      end
      Counterparties::AchUpdaterJob.perform_later if p_time.hour % 2 == 0
      KpiRecords::UpdateJob.perform_later if p_time.hour == KPI_HOUR
      if p_time.hour.in?(STATUS_UPDATE_HOURS)
        Transfers::UpdaterJob.perform_later
        Cards::UpdateJob.perform_later
      end
      Users::IvrKeyExpiryJob.perform_later
      CheckDeposits::StatusCheckerJob.perform_later

      if p_time.hour == PAY_SOMEONE_NOTIF_HOUR
        BillPayments::NotifyPaySomeoneJob.perform_later
      end

      Predictive::CullJob.perform_later
      Metrics::CaptureJob.perform_later
      Trackers::ProfileSyncJob.perform_later
      Kyc::UpserterJob.perform_later(from: 6.hours.ago.beginning_of_hour.to_s)
      AccountApplications::UpdaterJob.perform_later
      InternalAccounts::UpdaterJob.perform_later

      Maintenance::JanuaryDowntimeStartedJob.perform_later if is_downtime?
      true
    end

    def is_downtime?
      if ENV['SERVER_ENV'] == 'preprod'
        p_time.hour == 12 && p_time.month == 12 && p_time.year == 2021 &&
          p_time.day == 30
      else
        p_time.hour == 6 && p_time.month == 1 && p_time.year == 2022 &&
          p_time.day == 3
      end
    end

    # When updating, please update https://docs.google.com/document/d/19q53LHu4mtrN-kWd90zuvpozVMyV9teh3WkmQP_1FqA/edit#
    def run_daily
      if Time.current.month == 1 && Time.current.day == 1
        Holidays::NewYearsJob.perform_later
      end
      if Time.current.month == 2 && Time.current.day == 14
        Holidays::ValentinesDayJob.perform_later
      end
      if ENV['SERVER_ENV'] == 'preprod'
        if Time.current.month == 12 && Time.current.year == 2021 &&
             Time.current.day == 30
          Maintenance::JanuaryDowntimeComingSoonJob.perform_later
        end
      else
        if Time.current.month == 12 && Time.current.year == 2021 &&
             Time.current.day == 31
          Maintenance::JanuaryDowntimeComingSoonJob.perform_later
        end
      end

      Holidays::FundReminderJob.perform_later

      Alerter::ExpireJob.perform_later

      Banks::FeatureGateUpdaterJob.perform_later

      Cards::UsageReminderJob.perform_later
      Cards::SentReminderJob.perform_later

      AccountApplications::ReminderJob.perform_later

      Accounts::StatementSyncJob.perform_later
      Accounts::FundAccountJob.perform_later
      Accounts::RiskUpdaterJob.perform_later

      Counterparties::ManualVerificationReminderJob.perform_later
      Counterparties::PlaidBalanceUpdaterJob.perform_later

      Conversations::StatusUpdaterJob.perform_later

      Users::BirthdayJob.perform_later
      Users::DirectDepositReminderJob.perform_later
      Users::FboDirectDepositReminderJob.perform_later

      Categories::FrequentlyUsedUpdaterJob.perform_later
      System::MetricsNotifierJob.perform_later

      # DataSync::PreprodSyncJob.perform_later if ENV['SERVER_ENV'] == 'preprod'
      ExternalAccounts::UpdateJob.perform_later

      BillPayments::UpdaterJob.perform_later
      BillPayments::ProcessorJob.perform_later
      BillPayments::CullJob.perform_later

      PendingDisbursements::ApplyJob.perform_later

      Transactions::HoldReleaserJob.perform_later

      Transfers::DepositNotifierJob.perform_later

      Reports::DailyToplineJob.perform_later
      Reports::MonthlyFeeJob.perform_later if p_time.day == FEE_REPORT_DAY

      if ENV.fetch('AUTOCREATE_FBO_ACCOUNTS_FOR_OPT_IN', false) == 'true'
        FboMigration::AccountCreatorJob.perform_later
      end

      if ENV['SARDINE_COUNTERPARTY_SYNC_ENABLED'] == 'true'
        Fraud::CounterpartySyncJob.perform_later
      end
      if ENV['SARDINE_USER_SYNC_ENABLED'] == 'true'
        Fraud::SubmitOnboardingDataJob.perform_later
      end
      Fraud::ScreeningSyncJob.perform_later

      canary_daily
      true
    end

    def canary_daily
      %w[
        check_deposits.stalled_checker
        check_deposits.failed_submit_checker
        check_deposits.upstream_parity_checker
        counterparties.auto_verification_checker
        transfers.upstream_parity_checker
        bills.find_out_of_plaid_sync
      ].map { |task| Canary::Feeder.trigger(task, { async: true }) }
    end

    def run_account_updates
      Accounts::UpdaterJob.perform_later
      true
    end
  end
end
