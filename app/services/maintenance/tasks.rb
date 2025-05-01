module Maintenance
  class Tasks
    DAY_ROLLOVER_HOUR = 0
    BALANCE_NOTIFIERS_HOUR = 1
    SUBSCRIPTION_INVOICE_HOUR = 1

    # sameday ACH cutoff is 8:30a PST
    # standard ACH cutoff is 12:45p PST
    TRANSFER_SAMEDAY_HOUR = 10
    TRANSFER_STANDARD_HOUR = 14
    TRANSFER_DIGEST_HOUR = TRANSFER_STANDARD_HOUR + 1
    PAYMENT_DIGEST_HOUR = TRANSFER_DIGEST_HOUR + 1
    TRANSFER_UPDATE_HOURS = [4, 8, 12, 16, 20]

    RISK_ASSESSMENT_STANDARD_HOUR = TRANSFER_STANDARD_HOUR - 1
    RISK_ASSESSMENT_SAMEDAY_HOUR = TRANSFER_SAMEDAY_HOUR - 1

    CARD_SHIPPED_NOTIF_HOUR = 9
    PAY_SOMEONE_NOTIF_HOUR = 8
    DOC_REQ_REMINDER_HOUR = 11

    STATEMENTS_DAY = 3
    INTEREST_CALC_DAY = 2 # needs to be before statements day
    INTEREST_PAY_DAY = 14
    INTEREST_PAY_HOUR = 11
    ENGAGEMENT_CALC_DAY = 1
    REVIEW_REQUEST_HOUR = 13

    delegate :month, :hour, :day, to: :runtime

    def runtime
      Time.current.in_time_zone('Eastern Time (US & Canada)')
    end

    def run_ten_minutes
      Cards::LimitUpdaterJob.perform_later
      Transactions::HoldReleaserJob.perform_later
      true
    end

    def run_hourly
      run_specific_hour_jobs
      run_every_hour_jobs
      Accounts::UpdaterJob.perform_later
      true
    end

    def run_daily
      run_every_day_jobs
      run_specific_day_jobs
      run_daily_canaries
      true
    end

    private

    def run_specific_hour_jobs
      ::Tasks::DailyRolloverJob.perform_later if hour == DAY_ROLLOVER_HOUR
      if hour == TRANSFER_STANDARD_HOUR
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
      if hour == TRANSFER_SAMEDAY_HOUR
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

      if hour == RISK_ASSESSMENT_STANDARD_HOUR
        Fraud::AssessTransferRiskJob.perform_later(service: :standard)
      end

      if hour == RISK_ASSESSMENT_SAMEDAY_HOUR
        Fraud::AssessTransferRiskJob.perform_later(service: :sameday)
      end

      if hour == TRANSFER_DIGEST_HOUR
        Mailers::TransferDigestMailerJob.perform_later
        AutomationPlus::AutomationReminderJob.perform_later
        AutomationInstances::DelayNotificationJob.perform_later
      end
      if hour == PAYMENT_DIGEST_HOUR
        Mailers::PaymentDigestMailerJob.perform_later
      end
      if hour == DOC_REQ_REMINDER_HOUR
        Mailers::DocRequestReminderJob.perform_later
        ChangeRequests::ReminderJob.perform_later
        Mailers::SubscriptionTrialEndingJob.perform_later
      end
      Mailers::DigestMailerJob.perform_later

      if hour == BALANCE_NOTIFIERS_HOUR
        Accounts::BalanceNotificationJob.perform_later
        Accounts::OverdrawnReminderJob.perform_later
      end

      Cards::CardOnItsWayJob.perform_later if hour == CARD_SHIPPED_NOTIF_HOUR

      Counterparties::AchUpdaterJob.perform_later if hour.even?

      Transfers::UpdaterJob.perform_later if hour.in?(TRANSFER_UPDATE_HOURS)

      # if day == INTEREST_PAY_DAY
      #   if hour == REVIEW_REQUEST_HOUR
      #     Reviews::SendReviewRequestEmailsJob.perform_later
      #   end
      #   if hour == INTEREST_PAY_HOUR
      #     Accounts::InterestProcessorJob.perform_later
      #   end
      # end

      return unless hour == SUBSCRIPTION_INVOICE_HOUR

      SubscriptionInvoices::ProcessorJob.perform_later
    end

    def run_every_hour_jobs
      Accounts::UpdaterJob.perform_later
      Users::IvrKeyExpiryJob.perform_later
      CheckDeposits::UpdaterJob.perform_later
      Predictive::CullJob.perform_later
      Metrics::CaptureJob.perform_later
      Trackers::ProfileSyncJob.perform_later
      Kyc::SyncJob.perform_later(from: 6.hours.ago.beginning_of_hour.to_s)
      AccountApplications::LowUpdaterJob.perform_later
      InternalAccounts::UpdaterJob.perform_later
      Astra::TokenRefreshJob.perform_later
    end

    def run_specific_day_jobs
      # Accounts::InterestCalculatorJob.perform_later if day == INTEREST_CALC_DAY
      # Statements::GenerateJob.perform_later if day == STATEMENTS_DAY

      if day == ENGAGEMENT_CALC_DAY
        Engagement::BankProfileUpdaterJob.perform_later
      end

      tomorrow = (runtime + 1.day).to_date
      if !tomorrow.on_weekend? && tomorrow.bank_holiday?
        Holidays::BankHolidayJob.perform_later
      end

      in_four_days = (runtime + 4.days).to_date
      if !in_four_days.on_weekend? && in_four_days.bank_holiday?
        Mailers::BankHolidayJob.perform_later
      end

      Holidays::NewYearsJob.perform_later if month == 1 && day == 1
      Holidays::ValentinesDayJob.perform_later if month == 2 && day == 14
    end

    def run_every_day_jobs
      AccountApplications::ReminderJob.perform_later
      AccountApplications::ManualReview::DocumentationNeededJob.perform_later
      Accounts::FundAccountJob.perform_later
      Accounts::RiskUpdaterJob.perform_later
      Accounts::RecurringIdentifierJob.perform_later
      Alerter::ExpireJob.perform_later
      AutomationInstances::ExpiryJob.perform_later
      AutomationInstances::UpserterJob.perform_later

      Banks::FeatureGateUpdaterJob.perform_later
      Bills::EnsureUpcomingPaymentsJob.perform_later
      BillPayments::ProcessorJob.perform_later
      BillPayments::CullJob.perform_later

      Categories::FrequentlyUsedUpdaterJob.perform_later
      Cards::UsageReminderJob.perform_later
      Cards::SentReminderJob.perform_later
      Conversations::StatusUpdaterJob.perform_later
      Conversations::StatusReminderJob.perform_later
      Counterparties::PlaidBalanceUpdaterJob.perform_later

      ExternalAccounts::UpdateJob.perform_later

      Fraud::ScreeningSyncJob.perform_later

      Holidays::FundReminderJob.perform_later

      Invitations::AdditionalOwnerReminderJob.perform_later
      Invitations::ExpiryJob.perform_later

      Limits::RevertOverrideJob.perform_later

      Users::BirthdayJob.perform_later
      Users::AnniversaryJob.perform_later

      PaycheckStreams::ExpiryJob.perform_later
      PaySomeone::ReminderJob.perform_later
      PendingDisbursements::ApplyJob.perform_later
      PersonApplications::ReviewUpdaterJob.perform_later
      Referrals::PayoutJob.perform_later
      Referrals::ExpirationJob.perform_later

      Transfers::DepositNotifierJob.perform_later
      Counterparties::UnusedArchiverJob.perform_later
      Accounts::Updater.enqueue_closed
      true
    end

    def run_daily_canaries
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
        companions.new_adult_checker
      ].map { |task| Canary::Feeder.trigger(task, { async: true }) }
    end
  end
end
