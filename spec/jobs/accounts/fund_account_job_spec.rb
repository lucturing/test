require 'rails_helper'

RSpec.describe Accounts::FundAccountJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) do
    create(:account, created_at: 14.days.ago, initially_funded_at: nil)
  end
  let!(:account2) do
    create(:account, created_at: 14.days.ago, initially_funded_at: 5.days.ago)
  end
  let!(:account3) do
    create(:account, created_at: 15.days.ago, initially_funded_at: nil)
  end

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

  it 'creates an activity event for the eligible accounts' do
    expect(ActivityEvent).to receive(:create).with(
      event: 'account_not_yet_funded', user: account.users.first
    )
    expect(ActivityEvent).to receive(:create).with(
      event: 'account_not_yet_funded', user: account.users.last
    )
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
