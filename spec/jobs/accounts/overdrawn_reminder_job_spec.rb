require 'rails_helper'

RSpec.describe Accounts::OverdrawnReminderJob, type: :job do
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

  it 'delivers an overdrawn reminder if 3 days overdrawn' do
    account.update(consecutive_overdraft_days: 3)
    expect(AccountMailer).to receive(:overdrawn_reminder).with(
      user: user,
      account: account
    ).and_return double(deliver: true)
    expect(AccountMailer).to receive(:overdrawn_reminder).with(
      user: partner,
      account: account
    ).and_return double(deliver: true)
    perform
  end

  it 'doesnt deliver an overdrawn reminder if 2 days overdrawn' do
    account.update(consecutive_overdraft_days: 2)
    expect(AccountMailer).to_not receive(:overdrawn_reminder)
    perform
  end

  it 'delivers an overdrawn reminder mailer if 14 days overdrawn' do
    account.update(consecutive_overdraft_days: 14)
    expect(AccountMailer).to receive(:overdrawn_reminder).with(
      user: user,
      account: account
    ).and_return double(deliver: true)
    expect(AccountMailer).to receive(:overdrawn_reminder).with(
      user: partner,
      account: account
    ).and_return double(deliver: true)
    perform
  end

  it 'doesnt deliver an overdrawn reminder mailer if one day overdrawn' do
    account.update(consecutive_overdraft_days: 0)
    expect(AccountMailer).to_not receive(:overdrawn_reminder)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
