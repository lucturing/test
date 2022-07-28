require 'rails_helper'

RSpec.describe PersonApplications::KycJob, type: :job do
  include ActiveJob::TestHelper
  let(:pa) { create(:person_application, external_id: 'abc123') }
  let(:perform) { described_class.new.perform(id: pa.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'triggers a sync' do
    sync = Kyc::Sync.new(person_application_id: 'abc123')
    expect(sync).to receive(:process)
    expect(Kyc::Sync).to receive(:new).with(
      person_application_id: 'abc123'
    ).and_return sync
    perform
  end

  it 'retries the job if no data is present' do
    allow_any_instance_of(Kyc::Sync).to receive(:process).and_return true
    s = PersonApplications::KycJob.set(wait_until: 1.minute.from_now)
    expect(s).to receive(:perform_later)
      .with(id: pa.id, retry_job: true)
      .and_call_original
    expect(PersonApplications::KycJob).to receive(:set).and_return s
    described_class.new.perform(id: pa.id, retry_job: true)
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
