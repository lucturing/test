require 'rails_helper'

RSpec.describe Mailers::TransferDigestMailerJob, type: :job do
  include ActiveJob::TestHelper
  let!(:digest_to_deliver) do
    TransferDigest.create(user: create(:user), process_date: Date.current)
  end
  let!(:digest_not_to_deliver) do
    TransferDigest.create(user: create(:user), process_date: 1.day.from_now)
  end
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

  it 'retries if the id cant be found yet' do
    expect {
      described_class.new.perform(id: 1234)
    }.to raise_error SafeJobRetryError
  end

  it 'delivers an eligible transfer digest if specified' do
    expect(digest_to_deliver).to receive(:deliver)
    expect(TransferDigest).to receive(:find_by).with(
      id: digest_to_deliver.id
    ).and_return digest_to_deliver

    described_class.new.perform(id: digest_to_deliver.id)
  end

  it 'enqueues ready for delivery digests' do
    expect(TransferDigest).to receive(:enqueue_ready_for_delivery)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
