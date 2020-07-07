require 'rails_helper'

RSpec.describe Tasks::OverviewPrefetcherJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user) }
  let(:perform) { described_class.new.perform(id: user.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'processes the prefetcher' do
    pre = Tasks::OverviewPrefetcher.new(user: user)
    expect(pre).to receive(:process)
    expect(Tasks::OverviewPrefetcher).to receive(:new).with(
      user: user
    ).and_return pre

    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
