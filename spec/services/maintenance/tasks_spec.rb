require 'rails_helper'

RSpec.describe Maintenance::Tasks do
  let(:subject) { Maintenance::Tasks.new }
  let(:p_time_start) do
    Time.now.utc.in_time_zone('Pacific Time (US & Canada)').beginning_of_day
  end

  describe '#run_hourly' do
    context 'Transfer Processing' do
      [Maintenance::Tasks::TRANSFER_HOUR].map do |i|
        it "enqueues the transfer processor job on the #{i} hour" do
          expect(Transfers::SubmittalJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::TRANSFER_HOUR]).map do |i|
        it "doenst enqueue the transfer processor job on the #{i} hour" do
          expect(Transfers::SubmittalJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'Balance Snapshots' do
      [Maintenance::Tasks::SNAPSHOT_HOUR].map do |i|
        it "enqueues the snapshot job on the #{i} hour" do
          expect(Accounts::BalanceSnapshotJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::SNAPSHOT_HOUR]).map do |i|
        it "doenst enqueue the snapshot job on the #{i} hour" do
          expect(Accounts::BalanceSnapshotJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end
    end

    context 'Balance Notification Updates' do
      [Maintenance::Tasks::BALANCE_UPDATE_HOUR].map do |i|
        it "enqueues the notification job on the #{i} hour" do
          expect(Accounts::BalanceNotificationJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::BALANCE_UPDATE_HOUR]).map do |i|
        it "doenst enqueue the notification job on the #{i} hour" do
          expect(Accounts::BalanceNotificationJob).to_not receive(
                                                            :perform_later
                                                          )
          Timecop.freeze(p_time_start + i.hours) { subject.run_hourly }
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

    it 'runs the digest mailer job every call' do
      expect(Mailers::DigestMailerJob).to receive(:perform_later)
      subject.run_hourly
    end
  end

  describe '#run_daily' do
    it 'enqueue the expected daily jobs' do
      expect(Alerter::ExpireJob).to receive(:perform_later)
      expect(Cards::UsageReminderJob).to receive(:perform_later)
      expect(AccountApplications::ReminderJob).to receive(:perform_later)
      expect(Accounts::CardOnItsWayJob).to receive(:perform_later)
      subject.run_daily
    end
  end

  describe '#run_account_updates' do
    it 'enqueues the update jobs' do
      expect(Accounts::UpdaterJob).to receive(:perform_later)
      subject.run_account_updates
    end
  end
end
