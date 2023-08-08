module Maintenance
  class Tasks
    ENQUEUE_BALANCE_UPDATES_HOUR = 3
    KPI_HOUR = 0

    # sameday ACH cutoff is 8:30a PST
    # standard ACH cutoff is 12:45p PST
    TRANSFER_STANDARD_HOUR = 11
    TRANSFER_SAMEDAY_HOUR = 7
    STATUS_UPDATE_HOURS = [0, 4, 8, 12, 16, 20]
    ENGAGEMENT_UPDATE_HOURS = [1, 5, 9, 13, 17, 21]
    TRANSFER_DIGEST_HOUR = TRANSFER_STANDARD_HOUR + 1
    PAYMENT_DIGEST_HOUR = TRANSFER_DIGEST_HOUR + 1
    RISK_ASSESSMENT_STANDARD_HOUR = TRANSFER_STANDARD_HOUR - 1
    RISK_ASSESSMENT_SAMEDAY_HOUR = TRANSFER_SAMEDAY_HOUR - 1

    PAY_SOMEONE_NOTIF_HOUR = 5
    DOC_REQ_REMINDER_HOUR = 8 # 8a PT, 11a ET
    FEE_REPORT_DAY = 1
    STATEMENTS_DAY = 3
    INTEREST_CALC_DAY = 3
    INTEREST_PAY_DAY = 14
    INTEREST_PAY_HOUR = 8
    ENGAGEMENT_CALC_DAY = 1
    REVIEW_REQUEST_HOUR = 10

    DAY_ROLLOVER_HOUR = 21 # 9p PT, 12a ET

    def p_time
      Time.now.utc.in_time_zone('Pacific Time (US & Canada)')
    end

    def run_ten_minutes
      Cards::LimitUpdaterJob.perform_later
      Maintenance::Tasks.new.run_account_updates
      true
    end

    def run_hourly
      if p_time.hour == DAY_ROLLOVER_HOUR
        ::Tasks::DailyRolloverJob.perform_later
      end

      if p_time.hour == RISK_ASSESSMENT_STANDARD_HOUR
        Fraud::AssessTransferRiskJob.perform_later(service: :standard)
      end

      if p_time.hour == RISK_ASSESSMENT_SAMEDAY_HOUR
        Fraud::AssessTransferRiskJob.perform_later(service: :sameday)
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
        AutomationPlus::PaycheckReminderJob.perform_later
        PaydayInstances::DelayNotificationJob.perform_later
      end
      if p_time.hour == PAYMENT_DIGEST_HOUR
        Mailers::PaymentDigestMailerJob.perform_later
      end
      if p_time.hour == DOC_REQ_REMINDER_HOUR
        Mailers::DocRequestReminderJob.perform_later
        ChangeRequests::ReminderJob.perform_later
        Mailers::SubscriptionTrialEndingJob.perform_later
      end
      Mailers::DigestMailerJob.perform_later

      if p_time.hour == ENQUEUE_BALANCE_UPDATES_HOUR
        Accounts::BalanceNotificationJob.perform_later
        Accounts::OverdrawnReminderJob.perform_later
      end
      Counterparties::AchUpdaterJob.perform_later if p_time.hour % 2 == 0

      # KpiRecords::UpdateJob.perform_later if p_time.hour == KPI_HOUR
      if p_time.hour.in?(STATUS_UPDATE_HOURS)
        Transfers::UpdaterJob.perform_later
      end

      if p_time.hour.in?(ENGAGEMENT_UPDATE_HOURS)
        Engagement::UserProfileUpdaterJob.perform_later
      end

      if p_time.day == INTEREST_PAY_DAY
        if p_time.hour == REVIEW_REQUEST_HOUR
          Reviews::SendReviewRequestEmailsJob.perform_later
        end
        if p_time.hour == INTEREST_PAY_HOUR
          Accounts::InterestProcessorJob.perform_later
        end
      end

      Users::IvrKeyExpiryJob.perform_later
      CheckDeposits::UpdaterJob.perform_later
      Predictive::CullJob.perform_later
      Metrics::CaptureJob.perform_later
      Trackers::ProfileSyncJob.perform_later
      Kyc::SyncJob.perform_later(from: 6.hours.ago.beginning_of_hour.to_s)
      AccountApplications::LowUpdaterJob.perform_later
      InternalAccounts::UpdaterJob.perform_later

      true
    end

    def run_daily
      if Time.current.month == 1 && Time.current.day == 1
        Holidays::NewYearsJob.perform_later
      end
      if Time.current.month == 2 && Time.current.day == 14
        Holidays::ValentinesDayJob.perform_later
      end

      if Time.current.day == INTEREST_CALC_DAY
        Accounts::InterestCalculatorJob.perform_later
      end

      tomorrow = (p_time + 1.day).to_date
      if !tomorrow.on_weekend? && tomorrow.bank_holiday?
        Holidays::BankHolidayJob.perform_later
      end

      in_four_days = (p_time + 4.days).to_date
      if !in_four_days.on_weekend? && in_four_days.bank_holiday?
        Mailers::BankHolidayJob.perform_later
      end
      Holidays::FundReminderJob.perform_later

      Alerter::ExpireJob.perform_later

      Banks::FeatureGateUpdaterJob.perform_later

      Cards::UsageReminderJob.perform_later
      Cards::SentReminderJob.perform_later

      AccountApplications::ReminderJob.perform_later
      AccountApplications::ManualReview::DocumentationNeededJob.perform_later

      Accounts::FundAccountJob.perform_later
      Accounts::RiskUpdaterJob.perform_later
      Accounts::RecurringIdentifierJob.perform_later

      Counterparties::PlaidBalanceUpdaterJob.perform_later

      Conversations::StatusUpdaterJob.perform_later

      Users::BirthdayJob.perform_later
      Users::AnniversaryJob.perform_later

      Categories::FrequentlyUsedUpdaterJob.perform_later

      ExternalAccounts::UpdateJob.perform_later

      Bills::EnsureUpcomingPaymentsJob.perform_later
      BillPayments::ProcessorJob.perform_later
      BillPayments::CullJob.perform_later
      PaySomeone::ReminderJob.perform_later

      Conversations::StatusReminderJob.perform_later

      PendingDisbursements::ApplyJob.perform_later

      Transactions::HoldReleaserJob.perform_later

      Transfers::DepositNotifierJob.perform_later

      Reports::MonthlyFeeJob.perform_later if p_time.day == FEE_REPORT_DAY
      Statements::GenerateJob.perform_later if p_time.day == STATEMENTS_DAY
      if p_time.day == ENGAGEMENT_CALC_DAY
        Engagement::BankProfileUpdaterJob.perform_later
      end

      Fraud::ScreeningSyncJob.perform_later
      Limits::RevertOverrideJob.perform_later
      Referrals::PayoutJob.perform_later
      Referrals::ExpirationJob.perform_later

      PaydayInstances::ExpiryJob.perform_later
      PaydayInstances::UpserterJob.perform_later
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
        bills.find_missing_upcoming_payments
        bills.ensure_upcoming_payments
        fraud_sync.counterparty_checker
        cards.limit_adjustment_checker
        cards.limit_sync_checker
        account_applications.enrollment_checker
      ].map { |task| Canary::Feeder.trigger(task, { async: true }) }
    end

    def run_account_updates
      Accounts::UpdaterJob.perform_later
      true
    end
  end
end
