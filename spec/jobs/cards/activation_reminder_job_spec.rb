require 'rails_helper'

RSpec.describe Cards::ActivationReminderJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect do
      described_class.perform_later
    end.to change(ActiveJob::Base.queue_adapter.enqueued_jobs, :size).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'queries all cards created more than 5 days ago and creates an alert' do
    not_yet_card = create(:card) # should have an alert created
    card = create(:card, created_at: 5.days.ago) # a little overlap
    expect{ perform }.to change(ActivityEvent, :count).by(1)
    event = ActivityEvent.last
    expect(event.user).to eq card.account.user
    expect(event.event).to eq 'card_awaiting_activation'
    expect(event.meta).to eq({ 'card_id' => card.id })
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
