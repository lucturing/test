require 'rails_helper'

RSpec.describe Maintenance::Tasks do
  let(:subject) { Maintenance::Tasks.new }
  let(:p_time_start) { Time.now.utc.in_time_zone("Pacific Time (US & Canada)").beginning_of_day }

  describe '#run_hourly' do
    context 'Balance Snapshots' do
      [Maintenance::Tasks::SNAPSHOT_HOUR].map do |i|
        it "enqueues the snapshot job on the #{i} hour" do
          expect(Accounts::BalanceSnapshotJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) do
            subject.run_hourly
          end
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::SNAPSHOT_HOUR]).map do |i|
        it "doenst enqueue the snapshot job on the #{i} hour" do
          expect(Accounts::BalanceSnapshotJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) do
            subject.run_hourly
          end
        end
      end
    end

    context 'Balance Notification Updates' do
      [Maintenance::Tasks::BALANCE_UPDATE_HOUR].map do |i|
        it "enqueues the notification job on the #{i} hour" do
          expect(Accounts::BalanceNotificationJob).to receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) do
            subject.run_hourly
          end
        end
      end

      ((0..23).to_a - [Maintenance::Tasks::BALANCE_UPDATE_HOUR]).map do |i|
        it "doenst enqueue the notification job on the #{i} hour" do
          expect(Accounts::BalanceNotificationJob).to_not receive(:perform_later)
          Timecop.freeze(p_time_start + i.hours) do
            subject.run_hourly
          end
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
      expect(Cards::UpdateCardJob).to receive(:perform_later)
      expect(Cards::UsageReminderJob).to receive(:perform_later)
      expect(AccountApplications::ReminderJob).to receive(:perform_later)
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