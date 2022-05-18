require 'rails_helper'

RSpec.describe Accounts::BalanceNotificationJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account, initially_funded_at: Time.now.utc) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let(:perform) do
    described_class.new.perform(account_id: account.id, user_id: user.id)
  end
  let(:job_double) { double(:job_double, perform_later: nil) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'safely fails if the account doesnt exist' do
    expect(Accounts::BalanceNotifier).to_not receive(:new)
    expect {
      described_class.new.perform(account_id: 1234, user_id: user.id)
    }.to_not raise_error
  end

  it 'triggers the notifier' do
    bn = Accounts::BalanceNotifier.new(account: account, user: user)
    expect(bn).to receive(:process)
    expect(Accounts::BalanceNotifier).to receive(:new).with(
      account: account,
      user: user
    ).and_return bn
    perform
  end

  it 'enqueues a job for each account' do
    allow_any_instance_of(Account).to receive(:current_balance).with(
      realtime: true
    ).and_return 0
    allow_any_instance_of(Account).to receive(:available_balance).with(
      realtime: true
    ).and_return 0
    expect(Accounts::BalanceNotificationJob).to receive(:set)
      .twice.and_return job_double
    expect(job_double).to receive(:perform_later).with(
      account_id: account.id,
      user_id: user.id
    )
    expect(job_double).to receive(:perform_later).with(
      account_id: account.id,
      user_id: account.users.last.id
    )
    described_class.new.perform
  end

  it 'enqueues the job at the correct time for the users timezone' do
    user.update(timezone: 'Saskatchewan')
    partner.update(timezone: 'Atlantic Standard Time')
    allow_any_instance_of(Account).to receive(:current_balance).with(
      realtime: true
    ).and_return 0
    allow_any_instance_of(Account).to receive(:available_balance).with(
      realtime: true
    ).and_return 0
    expect(Accounts::BalanceNotificationJob).to receive(:set).with(
      wait_until:
        DateTime.parse("#{Date.current} 8:30:00 (GMT-06:00) Saskatchewan")
    ).and_return job_double
    expect(Accounts::BalanceNotificationJob).to receive(:set).with(
      wait_until:
        DateTime.parse(
          "#{Date.current} 8:30:00 (GMT-04:00) Atlantic Standard Time"
        )
    ).and_return job_double
    described_class.new.perform
  end

  it 'fallsback to pacific time if formatted_timezone returns nil' do
    allow_any_instance_of(Account).to receive(:current_balance).with(
      realtime: true
    ).and_return 0
    allow_any_instance_of(Account).to receive(:available_balance).with(
      realtime: true
    ).and_return 0
    expect(Accounts::BalanceNotificationJob).to receive(:set)
      .with(
        wait_until:
          DateTime.parse("#{Date.current} 8:30:00 Pacific Time (US & Canada)")
      )
      .twice.and_return job_double
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
