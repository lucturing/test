require 'rails_helper'

RSpec.describe Maintenance::Tasks do
  let(:subject) { Maintenance::Tasks.new }
  let(:p_time_start) do
    Time.current.in_time_zone('Eastern Time (US & Canada)').beginning_of_day
  end

  describe '#run_ten_minutes' do
    it 'enqueues the card limit updater' do
      expect(Cards::LimitUpdaterJob).to receive(:perform_later)
      expect(Accounts::UpdaterJob).to receive(:perform_later)
      expect(Transactions::HoldReleaserJob).to receive(:perform_later)
      subject.run_ten_minutes
    end
  end

  describe '#run_hourly' do
    context 'Transfer Processing' do
      [Maintenance::Tasks::TRANSFER_STANDARD_HOUR].map do |i|
        it "enqueues the standard batch job on the #{i} hour" do
          expect(Transfers::StandardBatchJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::TRANSFER_STANDARD_HOUR]).map do |i|
        it "doesnt enqueue the standard batch job on the #{i} hour" do
          expect(Transfers::StandardBatchJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..24).to_a).map do |i|
        if i == Maintenance::Tasks::TRANSFER_SAMEDAY_HOUR
          it "enqueues the sameday batch job on the #{i} hour" do
            expect(Transfers::SamedayBatchJob).to receive(:perform_later)
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        else
          it "doesnt enqueue the sameday batch job on the #{i} hour" do
            expect(Transfers::SamedayBatchJob).to_not receive(:perform_later)
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        end
      end
    end

    context 'card shipment notification' do
      ((0..24).to_a).map do |i|
        if i == Maintenance::Tasks::CARD_SHIPPED_NOTIF_HOUR
          it "enqueues the card on its way job on the #{i} hour" do
            expect(Cards::CardOnItsWayJob).to receive(:perform_later)
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        else
          it "doesnt enqueue the card on its way job on the #{i} hour" do
            expect(Cards::CardOnItsWayJob).to_not receive(:perform_later)
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        end
      end
    end

    context 'smarter bill alerts notification' do
      ((0..24).to_a).map do |i|
        if i == Maintenance::Tasks::SMARTER_ALERTS_NOTIF_HOUR
          it "enqueues the job on the #{i} hour" do
            expect(Accounts::SmarterAlertsBillReminderJob).to receive(
              :perform_later
            )
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        else
          it "doesnt enqueue the job on the #{i} hour" do
            expect(Accounts::SmarterAlertsBillReminderJob).to_not(
              receive(:perform_later)
            )
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        end
      end
    end

    context 'interest pay day' do
      it 'enqueues the payment job at the appropriate hour on the 14th' do
        expect(Accounts::InterestProcessorJob).to receive(:perform_later)
        Timecop.freeze(
          Date
            .parse('2023-06-14')
            .in_time_zone('Eastern Time (US & Canada)')
            .beginning_of_day + 11.hours
        ) { subject.run_hourly }
      end

      it 'does not enqueue the payment job at the wrong hour on the 14th' do
        expect(Accounts::InterestProcessorJob).to_not receive(:perform_later)
        Timecop.freeze(
          Date
            .parse('2023-06-14')
            .in_time_zone('Eastern Time (US & Canada)')
            .beginning_of_day + 7.hours
        ) { subject.run_hourly }
      end

      it 'does not enqueue the payment job at the right hour on the 13th' do
        expect(Accounts::InterestProcessorJob).to_not receive(:perform_later)
        Timecop.freeze(
          Date
            .parse('2023-06-13')
            .in_time_zone('Eastern Time (US & Canada)')
            .beginning_of_day + 11.hours
        ) { subject.run_hourly }
      end
    end

    context 'Transfer risk assessment' do
      [Maintenance::Tasks::RISK_ASSESSMENT_STANDARD_HOUR].map do |i|
        it "enqueues the standard batch job on the #{i} hour" do
          expect(Fraud::AssessTransferRiskJob).to receive(:perform_later).with(
            service: :standard
          )
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::RISK_ASSESSMENT_STANDARD_HOUR])
        .map do |i|
        it "doesnt enqueue the standard batch job on the #{i} hour" do
          expect(Fraud::AssessTransferRiskJob).to_not(
            receive(:perform_later).with(service: :standard)
          )
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..24).to_a).map do |i|
        if i == Maintenance::Tasks::RISK_ASSESSMENT_SAMEDAY_HOUR
          it "enqueues the sameday batch job on the #{i} hour" do
            expect(Fraud::AssessTransferRiskJob).to receive(:perform_later)
              .with(service: :sameday)
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        else
          it "doesnt enqueue the sameday batch job on the #{i} hour" do
            expect(Fraud::AssessTransferRiskJob).to_not(
              receive(:perform_later).with(service: :sameday)
            )
            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        end
      end
    end

    context 'Transfer Digest Mailer Processing' do
      [Maintenance::Tasks::TRANSFER_DIGEST_HOUR].map do |i|
        it "enqueues the transfer digest mailer job on the #{i} hour" do
          expect(Mailers::TransferDigestMailerJob).to receive(:perform_later)
          expect(AutomationPlus::AutomationReminderJob).to receive(
            :perform_later
          )
          expect(AutomationInstances::DelayNotificationJob).to receive(
            :perform_later
          )
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::TRANSFER_DIGEST_HOUR]).map do |i|
        it "doesnt enqueue the transfer digest mailer job on the #{i} hour" do
          expect(Mailers::TransferDigestMailerJob).to_not(
            receive(:perform_later)
          )
          expect(AutomationPlus::AutomationReminderJob).to_not(
            receive(:perform_later)
          )
          expect(AutomationInstances::DelayNotificationJob).to_not(
            receive(:perform_later)
          )

          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'Payment Digest Mailer Processing' do
      it "enqueues the transfer digest mailer job on the #{described_class::PAYMENT_DIGEST_HOUR} hour" do
        expect(Mailers::PaymentDigestMailerJob).to receive(:perform_later)
        Timecop.freeze(
          p_time_start + described_class::PAYMENT_DIGEST_HOUR.hours
        ) { subject.run_hourly }
      end

      ((0..23).to_a - [Maintenance::Tasks::PAYMENT_DIGEST_HOUR]).map do |i|
        it "doesnt enqueue the transfer digest mailer job on the #{i} hour" do
          expect(Mailers::PaymentDigestMailerJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'Balance Snapshots' do
      [Maintenance::Tasks::DAY_ROLLOVER_HOUR].map do |i|
        it "enqueues the snapshot job on the #{i} hour" do
          expect(Tasks::DailyRolloverJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::DAY_ROLLOVER_HOUR]).map do |i|
        it "doesnt enqueue the snapshot job on the #{i} hour" do
          expect(Tasks::DailyRolloverJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'Balance Notification Updates' do
      [Maintenance::Tasks::BALANCE_NOTIFIERS_HOUR].map do |i|
        it "enqueues the notification job on the #{i} hour" do
          expect(Accounts::BalanceNotificationJob).to receive(:perform_later)
          expect(Accounts::OverdrawnReminderJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::BALANCE_NOTIFIERS_HOUR]).map do |i|
        it "doesnt enqueue the notification job on the #{i} hour" do
          expect(Accounts::BalanceNotificationJob).to_not receive(
                                                            :perform_later
                                                          )
          expect(Accounts::OverdrawnReminderJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'documentation request reminder notification' do
      ((0..24).to_a).map do |i|
        if i == Maintenance::Tasks::DOC_REQ_REMINDER_HOUR
          it "enqueues the reminder job on the #{i} hour" do
            expect(Mailers::DocRequestReminderJob).to receive(:perform_later)
            expect(ChangeRequests::ReminderJob).to receive(:perform_later)
            expect(Mailers::SubscriptionTrialEndingJob).to receive(
              :perform_later
            )

            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        else
          it "doesnt enqueue the notification job on the #{i} hour" do
            expect(Mailers::DocRequestReminderJob).to_not(
              receive(:perform_later)
            )
            expect(ChangeRequests::ReminderJob).to_not(receive(:perform_later))
            expect(Mailers::SubscriptionTrialEndingJob).to_not(
              receive(:perform_later)
            )

            Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
          end
        end
      end
    end

    context 'ACH Updater Job' do
      [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22].map do |i|
        it "enqueues the job on the #{i} hour" do
          expect(Counterparties::AchUpdaterJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      [1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23].map do |i|
        it "doesnt enqueue the job on the #{i} hour" do
          expect(Counterparties::AchUpdaterJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'Status Update' do
      described_class::USER_ENGAGEMENT_UPDATE_HOURS.map do |i|
        it "enqueues the job on the #{i} hour" do
          expect(Engagement::UserProfileUpdaterJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
      ignored_hours =
        (0..24).to_a - described_class::USER_ENGAGEMENT_UPDATE_HOURS
      ignored_hours.map do |i|
        it "doesnt enqueue the job on the #{i} hour" do
          expect(Engagement::UserProfileUpdaterJob).to_not receive(
                                                             :perform_later
                                                           )
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'Status Update' do
      [4, 8, 12, 16, 20].map do |i|
        it "enqueues the job on the #{i} hour" do
          expect(Transfers::UpdaterJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      [
        1,
        2,
        3,
        5,
        6,
        7,
        9,
        10,
        11,
        13,
        14,
        15,
        17,
        18,
        19,
        21,
        22,
        23
      ].map do |i|
        it "doesnt enqueue the job on the #{i} hour" do
          expect(Transfers::UpdaterJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    it 'runs the digest mailer job every call' do
      expect(Mailers::DigestMailerJob).to receive(:perform_later)
      subject.run_hourly
    end

    it 'runs the ivr key expiry job every call' do
      expect(Users::IvrKeyExpiryJob).to receive(:perform_later)
      subject.run_hourly
    end

    it 'runs the check status job every call' do
      expect(CheckDeposits::UpdaterJob).to receive(:perform_later)
      subject.run_hourly
    end

    it 'runs the check status job every call' do
      expect(Trackers::ProfileSyncJob).to receive(:perform_later)
      subject.run_hourly
    end

    it 'runs the metrics job every call' do
      expect(Metrics::CaptureJob).to receive(:perform_later)
      subject.run_hourly
    end

    it 'runs the KYC sync every call' do
      expect(Kyc::SyncJob).to receive(:perform_later).with(
        from: 6.hours.ago.beginning_of_hour.to_s
      )
      subject.run_hourly
    end

    it 'runs the account app updater' do
      expect(AccountApplications::LowUpdaterJob).to receive(:perform_later)
      subject.run_hourly
    end

    it 'runs the internal account updater' do
      expect(InternalAccounts::UpdaterJob).to receive(:perform_later)
      subject.run_hourly
    end
  end

  describe '#run_daily' do
    it 'enqueue the expected daily jobs' do
      expect(Holidays::FundReminderJob).to receive(:perform_later)
      expect(Alerter::ExpireJob).to receive(:perform_later)
      expect(Cards::UsageReminderJob).to receive(:perform_later)
      expect(Cards::SentReminderJob).to receive(:perform_later)
      expect(Conversations::StatusReminderJob).to receive(:perform_later)
      expect(AccountApplications::ReminderJob).to receive(:perform_later)

      expect(Categories::FrequentlyUsedUpdaterJob).to receive(:perform_later)
      expect(ExternalAccounts::UpdateJob).to receive(:perform_later)
      expect(Bills::EnsureUpcomingPaymentsJob).to receive(:perform_later)
      expect(BillPayments::ProcessorJob).to receive(:perform_later)
      expect(BillPayments::CullJob).to receive(:perform_later)
      expect(PaySomeone::ReminderJob).to receive(:perform_later)
      expect(PendingDisbursements::ApplyJob).to receive(:perform_later)
      expect(Users::BirthdayJob).to receive(:perform_later)
      expect(Users::AnniversaryJob).to receive(:perform_later)
      expect(Counterparties::PlaidBalanceUpdaterJob).to receive(:perform_later)

      expect(Transfers::DepositNotifierJob).to receive(:perform_later)
      expect(Accounts::RiskUpdaterJob).to receive(:perform_later)
      expect(Banks::FeatureGateUpdaterJob).to receive(:perform_later)
      expect(Accounts::RecurringIdentifierJob).to receive(:perform_later)

      expect(Fraud::ScreeningSyncJob).to receive(:perform_later)
      expect(Limits::RevertOverrideJob).to receive(:perform_later)
      expect(Referrals::PayoutJob).to receive(:perform_later)
      expect(Referrals::ExpirationJob).to receive(:perform_later)
      expect(AutomationInstances::ExpiryJob).to receive(:perform_later)
      expect(AutomationInstances::UpserterJob).to receive(:perform_later)
      expect(Counterparties::UnusedArchiverJob).to receive(:perform_later)

      %w[
        check_deposits.stalled_checker
        check_deposits.failed_submit_checker
        check_deposits.upstream_parity_checker
        counterparties.auto_verification_checker
        transfers.upstream_parity_checker
        bills.find_out_of_plaid_sync
        bills.ensure_upcoming_payments
        bills.find_missing_upcoming_payments
        fraud_sync.counterparty_checker
        cards.limit_adjustment_checker
        cards.limit_sync_checker
        account_applications.enrollment_checker
      ].map do |task|
        expect(Canary::Feeder).to receive(:trigger).with(task, { async: true })
      end
      subject.run_daily
    end

    context 'bank holiday comms' do
      let(:holiday) { Time.parse('2023-02-20 05:00:00 -0500') }

      it 'enqueues the bank holiday job the day before a holiday' do
        Timecop.freeze(holiday - 1.day) do
          expect(Holidays::BankHolidayJob).to receive(:perform_later)
          subject.run_daily
        end
      end

      it 'does not enqueue the bank holiday job 2 days before a holiday' do
        Timecop.freeze(holiday - 2.days) do
          expect(Holidays::BankHolidayJob).to_not receive(:perform_later)
          subject.run_daily
        end
      end

      it 'enqueues the bank holiday job 4 days before a holiday' do
        Timecop.freeze(holiday - 4.days) do
          expect(Mailers::BankHolidayJob).to receive(:perform_later)
          subject.run_daily
        end
      end

      it 'does not enqueue the bank holiday job 3 days before a holiday' do
        Timecop.freeze(holiday - 3.days) do
          expect(Mailers::BankHolidayJob).to_not receive(:perform_later)
          subject.run_daily
        end
      end
    end

    it 'enqueues the new years job on Jan 1st' do
      Timecop.freeze(
        Time
          .current
          .in_time_zone('Eastern Time (US & Canada)')
          .beginning_of_year
      ) do
        expect(Holidays::NewYearsJob).to receive(:perform_later)
        subject.run_daily
      end

      Timecop.freeze(
        Time
          .current
          .in_time_zone('Eastern Time (US & Canada)')
          .beginning_of_year + 1.day
      ) do
        expect(Holidays::NewYearsJob).to_not receive(:perform_later)
        subject.run_daily
      end
    end

    it 'enqueues the interest calculator on the 3rd' do
      Timecop.freeze(Date.parse('2022-05-03')) do
        expect(Accounts::InterestCalculatorJob).to receive(:perform_later)
        subject.run_daily
      end

      Timecop.freeze(Date.parse('2022-05-04')) do
        expect(Accounts::InterestCalculatorJob).to_not receive(:perform_later)
        subject.run_daily
      end
    end

    it 'enqueues the bank engagement calc job on the 1st' do
      Timecop.freeze(
        Time
          .current
          .in_time_zone('Eastern Time (US & Canada)')
          .beginning_of_month
      ) do
        expect(Engagement::BankProfileUpdaterJob).to receive(:perform_later)
        subject.run_daily
      end

      Timecop.freeze(
        Time
          .current
          .in_time_zone('Eastern Time (US & Canada)')
          .beginning_of_year + 1.day
      ) do
        expect(Engagement::BankProfileUpdaterJob).to_not receive(:perform_later)
        subject.run_daily
      end
    end

    it 'enqueues the statements job on the 5th' do
      Timecop.freeze(
        Time
          .current
          .in_time_zone('Eastern Time (US & Canada)')
          .beginning_of_month + 2.days + 12.hours
      ) do
        expect(Statements::GenerateJob).to receive(:perform_later)
        subject.run_daily
      end

      Timecop.freeze(Time.now.utc.beginning_of_year + 1.day) do
        expect(Statements::GenerateJob).to_not receive(:perform_later)
        subject.run_daily
      end
    end

    it 'enqueues the valentines day job on Feb 14th' do
      Timecop.freeze(
        Time
          .current
          .in_time_zone('Eastern Time (US & Canada)')
          .beginning_of_year + 1.months + 13.days
      ) do
        expect(Time.now.utc.day).to eq (14)
        expect(Time.now.utc.month).to eq (2)
        expect(Holidays::ValentinesDayJob).to receive(:perform_later)
        subject.run_daily
      end

      Timecop.freeze(
        Time
          .current
          .in_time_zone('Eastern Time (US & Canada)')
          .beginning_of_year + 1.month + 14.days
      ) do
        expect(Time.now.utc.day).to eq (15)
        expect(Time.now.utc.month).to eq (2)
        expect(Holidays::ValentinesDayJob).to_not receive(:perform_later)
        subject.run_daily
      end
    end
  end
end
