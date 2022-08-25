require 'rails_helper'

RSpec.describe Accounts::BalanceNotificationJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account, initially_funded_at: Time.now.utc) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let(:perform) { described_class.new.perform(user_id: user.id) }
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

  it 'safely fails if the user doesnt exist' do
    expect(ActivityEvent).to_not receive(:create)
    expect { described_class.new.perform(user_id: 1234) }.to_not raise_error
  end

  it 'triggers the activity async' do
    expect(ActivityEvent).to receive(:create)
      .with(event: 'balance_update', user: user, meta: { async: true })
      .and_call_original
    expect { perform }.to change(ActivityEvent, :count).by(1)
  end

  it 'enqueues a job for each account' do
    expect(Accounts::BalanceNotificationJob).to receive(:set)
      .twice.and_return job_double
    expect(job_double).to receive(:perform_later).with(user_id: user.id)
    expect(job_double).to receive(:perform_later).with(user_id: partner.id)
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
