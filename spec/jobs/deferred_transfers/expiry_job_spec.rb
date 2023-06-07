require 'rails_helper'

RSpec.describe DeferredTransfers::ExpiryJob, type: :job do
  include ActiveJob::TestHelper

  let(:obj) { create(:deferred_transfer, created_at: 6.days.ago) }
  let(:perform) { described_class.new.perform(id: obj.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'with an id' do
    it 'runs the expirer' do
      exp = DeferredTransfers::Expirer.new(deferred_transfer: obj)
      expect(exp).to receive(:process).and_call_original
      expect(DeferredTransfers::Expirer).to receive(:new)
        .with(deferred_transfer: obj)
        .and_return(exp)
      perform
    end
  end

  context 'without an id' do
    it 'enqueues the job' do
      expect(DeferredTransfers::ExpiryJob).to receive(:perform_later).with(
        id: obj.id
      )
      described_class.new.perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
