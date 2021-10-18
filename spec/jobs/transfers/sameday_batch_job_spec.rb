require 'rails_helper'

RSpec.describe Transfers::SamedayBatchJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'enqueues sameday processors' do
    expect_any_instance_of(Transfers::BatchSetup).to receive(
      :enqueue_sameday_batch
    ).and_call_original
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
