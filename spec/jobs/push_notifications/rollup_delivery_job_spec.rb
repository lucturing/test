require 'rails_helper'

RSpec.describe PushNotifications::RollupDeliveryJob, type: :job do
  include ActiveJob::TestHelper

  let(:push_rollup) { create(:push_rollup) }
  subject(:job) do
    described_class.perform_later(push_rollup_id: push_rollup.id)
  end

  before { allow_any_instance_of(User).to receive(:hive_subscribe) }

  it 'queues the job' do
    job
    expect(
      ActiveJob::Base
        .queue_adapter
        .enqueued_jobs
        .select { |j| j[:job] == PushNotifications::RollupDeliveryJob }
        .count
    ).to eq 1
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'tells the push rollup to deliver itself' do
    expect_any_instance_of(PushRollup).to receive(:deliver)
    perform_enqueued_jobs { job }
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
