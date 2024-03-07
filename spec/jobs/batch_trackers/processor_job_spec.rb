require 'rails_helper'

RSpec.describe BatchTrackers::ProcessorJob, type: :job do
  include ActiveJob::TestHelper
  let(:batch_tracker) do
    create(
      :batch_tracker,
      schedule_date: Date.current,
      account: create(:account)
    )
  end

  let(:perform) { described_class.new.perform(id: batch_tracker.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('transfers')
  end

  it 'processes a single batch if an id is provided' do
    expect(BatchTracker).to receive(:find_by)
      .with(id: batch_tracker.id)
      .and_return(batch_tracker)
    updater = BatchTrackers::Processor.new(batch: batch_tracker)
    expect(updater).to receive(:process)
    expect(BatchTrackers::Processor).to receive(:new).with(
      batch: batch_tracker
    ).and_return updater
    perform
  end

  it 'raises a safe retry if it cant be found' do
    expect {
      described_class.new.perform(id: 123)
    }.to raise_error SafeJobRetryError
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
