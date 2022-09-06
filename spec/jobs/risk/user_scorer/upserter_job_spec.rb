require 'rails_helper'

RSpec.describe Risk::UserScorer::UpserterJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user) }

  let(:perform) { described_class.new.perform(id: user.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'triggers the upserter' do
    up = Risk::UserScorer::Upserter.new(user: user)
    expect(up).to receive(:process)
    expect(Risk::UserScorer::Upserter).to receive(:new).with(
      user: user
    ).and_return up
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
