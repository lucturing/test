require 'rails_helper'

RSpec.describe Mailers::DigestMailerJob, type: :job do
  include ActiveJob::TestHelper
  let!(:digest_to_deliver) { MessageDigest.create(user: create(:user), deliver_after: 2.minutes.ago) }
  let!(:digest_not_to_deliver) { MessageDigest.create(user: create(:user), deliver_after: 2.minutes.from_now) }
  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect do
      described_class.perform_later
    end.to change(ActiveJob::Base.queue_adapter.enqueued_jobs, :size).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'delivers all eligible message digests' do
    expect(digest_to_deliver).to receive(:deliver)
    expect(MessageDigest).to receive(:ready_to_deliver).and_return [digest_to_deliver]
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
