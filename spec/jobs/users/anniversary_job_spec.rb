require 'rails_helper'

RSpec.describe Users::AnniversaryJob, type: :job do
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

  it 'creates an activity event for every user whos anniversary is today' do
    user = create(:user)
    user.profile.update(anniversary: Date.current)
    user2 = create(:user)
    user2.profile.update(anniversary: 2.days.ago)
    expect { perform }.to change(ActivityEvent, :count).by(1)
    expect(user.reload.activity_events.last.event).to eq 'anniversary'
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
