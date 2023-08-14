require 'rails_helper'

RSpec.describe Webhooks::TreasuryPrimeJob, type: :job do
  include ActiveJob::TestHelper
  let(:record) { create(:webhook_record) }

  let(:perform) { described_class.new.perform(id: record.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the low queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'triggers the processor' do
    tp = Webhooks::TreasuryPrime.new(record: record)
    expect(tp).to receive(:process)
    expect(Webhooks::TreasuryPrime).to receive(:new).with(
      record: record
    ).and_return tp
    described_class.new.perform(id: record.id)
  end

  it 'raises a safe retry if the record isnt found yet' do
    expect {
      described_class.new.perform(id: '1234')
    }.to raise_error SafeJobRetryError
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
