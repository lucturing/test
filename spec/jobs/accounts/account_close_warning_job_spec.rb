require 'rails_helper'

RSpec.describe Accounts::AccountCloseWarningJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }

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

  it 'creates an activity event for accounts with a $0 dollar balance for 70 days' do
    account.update(
      last_current_balance: 0,
      status: 'open',
      created_at: 70.days.ago.beginning_of_day
    )
    account.users.map do |user|
      expect(ActivityEvent).to receive(:create).with(
        event: 'low_balance_close_warning',
        user: user,
        meta: { id: account.id },
        async: true
      )
    end
    perform
  end

  it 'safely fails if the account has a balance above $0' do
    account.update(last_current_balance: 10, status: 'open')
    expect(ActivityEvent).to_not receive(:create)
    expect { perform }.to_not raise_error
  end

  it 'safely fails if the account has $0 dollar balance for less than 70 days' do
    account.update(
      last_current_balance: 0,
      status: 'open',
      created_at: 60.days.ago.beginning_of_day
    )
    expect(ActivityEvent).to_not receive(:create)
    expect { perform }.to_not raise_error
  end

  it 'doesnt create an activity event for an account that had a balance above $0 once in the last 70 days' do
    BalanceSnapshot.create(
      obj: account,
      recorded_at: 60.days.ago.beginning_of_day,
      available_balance: 10,
      current_balance: 10
    )
    expect(ActivityEvent).to_not receive(:create)
    expect { perform }.to_not raise_error
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
