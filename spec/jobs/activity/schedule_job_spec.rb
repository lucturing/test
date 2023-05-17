require 'rails_helper'

RSpec.describe Activity::ScheduleJob, type: :job do
  include ActiveJob::TestHelper

  let(:event_name) { Activity::Accounts::SetBillReserveReminder::EVENT }
  let(:args) do
    { event_name: event_name, user_id: user.id, meta: { something: :cool } }
  end
  let!(:user) { create :user }
  let(:perform) { described_class.perform_now(**args) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  it 'creates the event with provided args' do
    expect { perform }.to(change { ActivityEvent.count }.by(1))
    expect(ActivityEvent.last).to have_attributes(
      event: event_name,
      user: user,
      meta: {
        'something' => 'cool'
      }
    )
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
