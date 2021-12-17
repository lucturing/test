require 'rails_helper'

RSpec.describe Mailers::OverdrawnReminderMailerJob, type: :job do
  include ActiveJob::TestHelper

  let(:account) { create(:account, last_current_balance: -100) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'account is overdrawn for 3 days' do
    let!(:snapshot1) do
      create(
        :balance_snapshot,
        obj: account,
        recorded_at: 4.days.ago,
        current_balance: 100
      )
    end

    let!(:overdrawn_snapshots) do
      (1..3).map do |n|
        create(
          :balance_snapshot,
          obj: account,
          recorded_at: n.days.ago,
          current_balance: -100
        )
      end
    end

    it 'delivers an overdrawn reminder mailer' do
      expect(AccountMailer).to receive(:overdrawn_reminder).with(
        user: user
      ).and_return double(deliver: true)
      expect(AccountMailer).to receive(:overdrawn_reminder).with(
        user: partner
      ).and_return double(deliver: true)
      perform
    end
  end

  context 'account is overdrawn for 14 days ' do
    let!(:snapshot1) do
      create(
        :balance_snapshot,
        obj: account,
        recorded_at: 15.days.ago,
        current_balance: 100
      )
    end

    let!(:overdrawn_snapshots) do
      (1..14).map do |n|
        create(
          :balance_snapshot,
          obj: account,
          recorded_at: n.days.ago,
          current_balance: -100
        )
      end
    end

    it 'delivers an overdrawn reminder mailer' do
      expect(AccountMailer).to receive(:overdrawn_reminder).with(
        user: user
      ).and_return double(deliver: true)
      expect(AccountMailer).to receive(:overdrawn_reminder).with(
        user: partner
      ).and_return double(deliver: true)
      perform
    end
  end

  context 'account is overdrawn for two days' do
    let!(:snapshot1) do
      create(
        :balance_snapshot,
        obj: account,
        recorded_at: 3.days.ago,
        current_balance: 100
      )
    end

    let!(:overdrawn_snapshots) do
      (1..2).map do |n|
        create(
          :balance_snapshot,
          obj: account,
          recorded_at: n.days.ago,
          current_balance: -100
        )
      end
    end

    it 'it wont deliver the mailer' do
      expect(AccountMailer).to_not receive(:overdrawn_reminder)
      perform
    end
  end

  context 'account is overdrawn for 15 days' do
    let!(:snapshot1) do
      create(
        :balance_snapshot,
        obj: account,
        recorded_at: 16.days.ago,
        current_balance: 100
      )
    end

    let!(:overdrawn_snapshots) do
      (1..15).map do |n|
        create(
          :balance_snapshot,
          obj: account,
          recorded_at: n.days.ago,
          current_balance: -100
        )
      end
    end
    it 'it wont deliver the mailer' do
      expect(AccountMailer).to_not receive(:overdrawn_reminder)
      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
