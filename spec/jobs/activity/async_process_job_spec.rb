require 'rails_helper'

RSpec.describe Activity::AsyncProcessJob, type: :job do
  include ActiveJob::TestHelper
  let(:event) { ActivityEvent.create(user: create(:user), event: 'new_comment') }
  let(:perform) { described_class.new.perform(activity_event_id: event.id) }

  it 'enqueues the job' do
    expect do
      described_class.perform_later
    end.to change(ActiveJob::Base.queue_adapter.enqueued_jobs, :size).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'finds the event and process it through the manager' do
    expect(ActivityEvent).to receive(:find_by).with(id: event.id).and_return event
    mgr = Activity::Manager.new(activity_event: event)
    expect(mgr).to receive(:process).with(skip_async: true)
    expect(Activity::Manager).to receive(:new).with(activity_event: event).and_return mgr
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
