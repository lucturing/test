require 'rails_helper'

RSpec.describe DeferredTransfers::ProcessorJob, type: :job do
  include ActiveJob::TestHelper

  let(:obj) { create(:deferred_transfer) }
  let(:perform) { described_class.new.perform(id: obj.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  context 'with an id' do
    it 'runs the processor' do
      exp = DeferredTransfers::Processor.new(deferred_transfer: obj)
      expect(exp).to receive(:process)
      expect(DeferredTransfers::Processor).to receive(:new)
        .with(deferred_transfer: obj)
        .and_return(exp)
      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
