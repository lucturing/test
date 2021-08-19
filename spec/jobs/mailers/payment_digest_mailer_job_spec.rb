require 'rails_helper'

RSpec.describe Mailers::PaymentDigestMailerJob, type: :job do
  include ActiveJob::TestHelper
  let!(:delivered_digest) do
    PaymentDigest.create(
      user: create(:user),
      process_date: 1.day.ago,
      delivered_at: 1.day.ago
    )
  end
  let!(:digest_to_deliver) do
    PaymentDigest.create(user: create(:user), process_date: Date.current)
  end
  let!(:digest_not_to_deliver) do
    PaymentDigest.create(user: create(:user), process_date: 1.day.from_now)
  end
  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue('low')
  end

  it 'retries if the id cant be found yet' do
    expect {
      described_class.new.perform(id: 1234)
    }.to raise_error SafeJobRetryError
  end

  it 'delivers an eligible payment digest if specified' do
    expect(digest_to_deliver).to receive(:deliver)
    expect(PaymentDigest).to receive(:find_by).with(
      id: digest_to_deliver.id
    ).and_return digest_to_deliver

    described_class.new.perform(id: digest_to_deliver.id)
  end

  it 'does not deliver ineligible payment digests' do
    expect(delivered_digest).to_not receive(:deliver)
    expect(PaymentDigest).to receive(:find_by).with(
      id: delivered_digest.id
    ).and_return delivered_digest

    described_class.new.perform(id: delivered_digest.id)
  end

  it 'enqueues ready for delivery digests' do
    expect(PaymentDigest).to receive(:enqueue_ready_for_delivery)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
