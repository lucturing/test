require 'rails_helper'

RSpec.describe Accounts::CardOnItsWayJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account, created_at: 1.days.ago) }
  let!(:account2) { create(:account, created_at: 2.days.ago) }
  let!(:account3) { create(:account, created_at: Time.now.utc) }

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

  it 'creates an activity event for each user for each account created yesterday' do
    expect(ActivityEvent).to receive(:create).with(
      user: account.users.first,
      event: 'account_card_on_its_way',
      meta: { id: account.id }
    )

    expect(ActivityEvent).to receive(:create).with(
      user: account.users.last,
      event: 'account_card_on_its_way',
      meta: { id: account.id }
    )
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
