require 'rails_helper'

RSpec.describe Cards::AttritionJob, type: :job do
  include ActiveJob::TestHelper

  let!(:account) { create(:account) }
  let(:bob_ross) { account.users.first }
  let!(:another_account) { create(:account) }
  let(:doug_ross) { another_account.users.first }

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

  it 'creates an activity event for all cards created 30 days ago with no transactions' do
    valid_card_to_notify =
      create(
        :card,
        user: bob_ross,
        account: account,
        status: 'active',
        created_at: 46.days.ago,
        last_transaction_at: 45.days.ago
      )
    card =
      create(
        :card,
        user: doug_ross,
        account: another_account,
        created_at: 45.days.ago,
        last_transaction_at: nil,
        status: 'active'
      )

    expect { perform }.to change(ActivityEvent, :count).by(1)
    event = ActivityEvent.last
    expect(event.user).to eq bob_ross
    expect(event.event).to eq 'card_attrition'
    expect(event.meta).to eq({ 'id' => valid_card_to_notify.id })
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
