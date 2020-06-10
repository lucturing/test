require 'rails_helper'

RSpec.describe Cards::UsageReminderJob, type: :job do
  include ActiveJob::TestHelper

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

  it 'creates an activity event for all cards created 10 days ago with no transactions' do
    not_yet_card = create(:card, status: 'active', created_at: 9.days.ago) # should have an alert created
    card = create(:card, created_at: 10.days.ago, status: 'active') # a little overlap
    card2 =
      create(
        :card,
        created_at: 10.days.ago,
        status: 'active',
        last_transaction_at: 2.days.ago
      )
    expect { perform }.to change(ActivityEvent, :count).by(1)
    event = ActivityEvent.last
    expect(event.user).to eq card.account.users.first
    expect(event.event).to eq 'use_card_reminder'
    expect(event.meta).to eq({ 'id' => card.id })
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
